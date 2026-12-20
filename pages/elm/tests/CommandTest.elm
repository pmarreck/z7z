module CommandTest exposing (suite)

import Command exposing (Command(..), Method(..), Selection, files, parse)
import Expect
import Test exposing (Test, describe, test)


defaults : Selection
defaults =
    { method = Copy, files = [ "readings.csv" ] }


suite : Test
suite =
    describe "Command.parse"
        [ test "fixture order matches the Wasm mask bits" <|
            \_ -> Expect.equal [ "notes.txt", "readings.csv", "station.json" ] files
        , describe "lab commands and native aliases" <|
            List.map
                (\( line, expected ) ->
                    test line <| \_ -> Expect.equal (Ok expected) (parse defaults line)
                )
                [ ( "create", Create defaults )
                , ( "z7z create", Create defaults )
                , ( "inspect", Inspect )
                , ( "verify", Verify )
                , ( "flip", Flip )
                , ( "reset", Reset )
                , ( "  VerIfY  ", Verify )
                , ( "help", Help )
                , ( "-h", Help )
                , ( "z7z --help", Help )
                , ( "list sample.7z", Inspect )
                , ( "z7z l sample.7z", Inspect )
                , ( "test sample.7z", Verify )
                , ( "t sample.7z", Verify )
                , ( "a sample.7z notes.txt", Create (Selection Lzma2 [ "notes.txt" ]) )
                ]
        , describe "level 1 overrides Copy and preserves mask order" <|
            List.map
                (\flag ->
                    test flag <|
                        \_ ->
                            parse defaults ("create " ++ flag ++ " sample.7z station.json notes.txt")
                                |> Expect.equal (Ok (Create (Selection Lzma2 [ "notes.txt", "station.json" ])))
                )
                [ "-1", "--level 1", "-mx=1" ]
        , describe "native level 0 is not Copy" <|
            List.map
                (\flag ->
                    test flag <|
                        \_ ->
                            parse defaults ("z7z create " ++ flag ++ " sample.7z notes.txt")
                                |> Expect.equal (Err "The lab does not support LZMA2 level 0. Use -1 or try copy notes.txt.")
                )
                [ "-0", "--level 0", "-mx=0" ]
        , test "recover from level 0 with an explicit lab copy" <|
            \_ ->
                let
                    submit : String -> Result String Command
                    submit =
                        parse { defaults | method = Lzma2 }
                in
                case submit "a -0 sample.7z notes.txt station.json" of
                    Err _ ->
                        submit "copy notes.txt station.json"
                            |> Expect.equal (Ok (Create (Selection Copy [ "notes.txt", "station.json" ])))

                    Ok _ ->
                        Expect.fail "Level 0 unexpectedly created an archive"
        , test "a corrected invocation supplies its own files even with no UI selection" <|
            \_ ->
                let
                    submit : String -> Result String Command
                    submit =
                        parse { defaults | files = [] }
                in
                case submit "create" of
                    Err _ ->
                        submit "z7z a  --level 1\t sample.7z station.json readings.csv"
                            |> Expect.equal (Ok (Create (Selection Lzma2 [ "readings.csv", "station.json" ])))

                    Ok _ ->
                        Expect.fail "Bare create accepted an empty selection"
        , test "bare create validates UI names and duplicates too" <|
            \_ ->
                [ [ "../notes.txt" ], [ "notes.txt", "notes.txt" ] ]
                    |> List.map (\names -> parse { defaults | files = names } "create" |> Result.toMaybe)
                    |> Expect.equal [ Nothing, Nothing ]
        , describe "reject incomplete or unsupported input" <|
            List.map
                (\line ->
                    test ("reject: [" ++ line ++ "]") <|
                        \_ -> parse defaults line |> Expect.err
                )
                [ ""
                , "   "
                , "z7z"
                , "z7z z7z verify"
                , "verfy"
                , "reset now"
                , "help --bad"
                , "list other.7z"
                , "test sample.7z extra"
                , "t ./sample.7z"
                , "copy"
                , "z7z copy notes.txt"
                , "copy notes.txt notes.txt"
                , "copy notes.txt ../station.json"
                , "copy sample.7z notes.txt"
                , "copy -1 notes.txt"
                , "create -1"
                , "create sample.7z"
                , "create -1 other.7z notes.txt"
                , "create --level sample.7z notes.txt"
                , "create --level 1x sample.7z notes.txt"
                , "create -mx=2 sample.7z notes.txt"
                , "create -0 -1 sample.7z notes.txt"
                , "create --upload sample.7z notes.txt"
                , "create sample.7z notes.txt --bad"
                , "create sample.7z notes.txt station.json notes.txt"
                , "create sample.7z readings.csv unknown.txt"
                , "create sample.7z ../notes.txt"
                , "create sample.7z NOTES.TXT"
                ]
        ]
