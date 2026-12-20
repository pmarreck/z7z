module LabTest exposing (suite)

import Command
import Expect
import Json.Encode as E
import Lab exposing (Lab, Phase(..))
import LineEditor
import Prompt
import Test exposing (Test, describe, test)


response : Int -> E.Value
response serial =
    E.object
        [ ( "id", E.int serial )
        , ( "kind", E.string "result" )
        , ( "size", E.int 328 )
        , ( "result", E.int 1 )
        , ( "damaged", E.bool False )
        , ( "detail", E.int 0 )
        ]


start : Lab
start =
    Tuple.first (Lab.initial 0)


suite : Test
suite =
    describe "Archive lab"
        [ test "reset invalidates the old request" <|
            \_ ->
                Lab.submit "reset" start
                    |> Tuple.first
                    |> Lab.receive (response 1)
                    |> .phase
                    |> Expect.equal Loading
        , test "late success cannot revive a canceled worker" <|
            \_ ->
                Lab.cancel start
                    |> Tuple.first
                    |> Lab.receive (response 1)
                    |> .phase
                    |> Expect.equal Canceled
        , test "a busy worker cannot report success for a different command" <|
            \_ ->
                Lab.receive (response 1) start
                    |> Lab.submit "verify"
                    |> Tuple.first
                    |> Lab.submit "unknown"
                    |> Tuple.first
                    |> Lab.receive (response 2)
                    |> .invocation
                    |> Expect.equal "verify"
        , test "a malformed response cannot pass verification" <|
            \_ ->
                E.object [ ( "id", E.int 1 ), ( "kind", E.string "result" ) ]
                    |> (\value -> Lab.receive value start)
                    |> .status
                    |> Expect.equal (Just 1)
        , test "create does not verify even if the worker claims it did" <|
            \_ ->
                Lab.receive (response 1) start
                    |> Lab.submit "create"
                    |> Tuple.first
                    |> Lab.receive (response 2)
                    |> .status
                    |> Expect.equal (Just 1)
        , test "reselecting files preserves the actual archive order" <|
            \_ ->
                let
                    current : Lab
                    current =
                        Lab.receive (response 1) start

                    original : Command.Selection
                    original =
                        current.selection
                in
                Lab.choose { original | files = List.reverse original.files } current
                    |> .selection
                    |> Expect.equal original
        , test "invalid command does not mutate the last archive" <|
            \_ ->
                let
                    ready : Lab
                    ready =
                        Lab.receive (response 1) start

                    ( reject, effect ) =
                        Lab.submit "unknown" ready
                in
                Expect.equal ( ready.phase, Just 2, Nothing ) ( reject.phase, reject.status, effect )
        , test "a split arrow sequence moves the insertion point for Enter" <|
            \_ ->
                Prompt.feed "verfy\u{001B}[" Prompt.empty
                    |> Tuple.first
                    |> Prompt.feed "D\u{001B}[Di\u{000D}"
                    |> Tuple.second
                    |> Expect.equal [ "verify" ]
        , test "split CRLF submits one command, even across key chunks" <|
            \_ ->
                let
                    ( editor, submitted ) =
                        Prompt.feed "inspect\u{000D}" Prompt.empty
                in
                Expect.equal ( [ "inspect" ], [ "verify" ] )
                    ( submitted, Tuple.second (Prompt.feed "\nverify\u{000D}\n" editor) )
        , test "Ctrl+A and Ctrl+E edit both ends of a command" <|
            \_ ->
                Prompt.feed "erif\u{0001}v\u{0005}y\u{000D}" Prompt.empty
                    |> Tuple.second
                    |> Expect.equal [ "verify" ]
        , test "paste, both deletes and a boundary preserve the suffix" <|
            \_ ->
                Prompt.feed "viXfy\u{001B}[H\u{007F}\u{001B}[C\u{001B}[C\u{007F}\u{001B}[3~" Prompt.empty
                    |> Tuple.first
                    |> Prompt.paste "eri"
                    |> LineEditor.snapshot
                    |> Expect.equal { text = "verify", cursor = 4 }
        , test "history restores the draft and its insertion cell across wraps" <|
            \_ ->
                let
                    ( editor, _ ) =
                        Prompt.feed "inspect\u{000D}verify\u{001B}[D\u{001B}[A\u{001B}[B" Prompt.empty
                in
                Expect.equal ( { row = 1, column = 2 }, { row = 0, column = 10 } )
                    ( Prompt.position 8 editor, Prompt.position 40 editor )
        , test "unsupported CSI does not leak into pasted arguments" <|
            \_ ->
                Prompt.feed "copy\u{001B}[1;" Prompt.empty
                    |> Tuple.first
                    |> Prompt.feed "5D"
                    |> Tuple.first
                    |> Prompt.paste "\tnotes.txt\nstation.json"
                    |> LineEditor.snapshot
                    |> .text
                    |> Expect.equal "copy notes.txt station.json"
        ]
