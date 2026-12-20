module Workspace exposing (Actions, view)

import Command exposing (Method(..))
import Html exposing (Html, button, div, fieldset, h2, input, label, legend, output, p, span, text)
import Html.Attributes exposing (attribute, checked, class, disabled, id, style, type_, value)
import Html.Events exposing (onClick)
import Lab exposing (Lab, Phase(..), Report, Verdict(..))
import Prompt


type alias Actions msg =
    { method : Method -> msg
    , toggle : String -> msg
    , run : String -> msg
    , cancel : msg
    }


view : Actions msg -> List Int -> Lab -> Html msg -> Html msg
view actions sizes lab prompt =
    let
        busy : Bool
        busy =
            case lab.phase of
                Loading ->
                    True

                Running _ ->
                    True

                _ ->
                    False

        ( state, result ) =
            case lab.phase of
                Ready report ->
                    let
                        changed : Bool
                        changed =
                            lab.selection /= report.source

                        status : String
                        status =
                            if List.isEmpty lab.selection.files then
                                "Select a file"

                            else if changed then
                                "Create to apply changes"

                            else
                                "Local WebAssembly"
                    in
                    ( status, archive actions sizes changed report )

                Loading ->
                    ( "Loading", p [] [ text "Preparing the sample archive..." ] )

                Running _ ->
                    ( "Working", p [] [ text "Processing sample.7z..." ] )

                Failed message ->
                    ( "Failed", p [ attribute "role" "alert" ] [ text message ] )

                Canceled ->
                    ( "Canceled", p [] [ text "Archive discarded. Reset to start again." ] )

        ready : Bool
        ready =
            case lab.phase of
                Ready _ ->
                    True

                _ ->
                    False

        method : Method -> Html msg
        method option =
            button
                [ attribute "data-method"
                    (if option == Copy then
                        "0"

                     else
                        "1"
                    )
                , attribute "aria-pressed"
                    (if option == lab.selection.method then
                        "true"

                     else
                        "false"
                    )
                , disabled (not ready)
                , onClick (actions.method option)
                ]
                [ text (methodName option) ]

        file : String -> Int -> Html msg
        file name size =
            label []
                [ input
                    [ type_ "checkbox"
                    , value name
                    , checked (List.member name lab.selection.files)
                    , disabled (not ready)
                    , onClick (actions.toggle name)
                    ]
                    []
                , icon
                    (if String.endsWith ".csv" name then
                        "table"

                     else if String.endsWith ".txt" name then
                        "file-text"

                     else
                        "file-json"
                    )
                , text name
                , span [] [ text (bytes size) ]
                ]
    in
    div [ id "workspace" ]
        [ div [ class "bench" ]
            [ div [ class "inputs" ]
                [ div [ class "row" ]
                    [ h2 [] [ text "Source files" ]
                    , if busy then
                        button [ id "cancel", onClick actions.cancel ] [ icon "square", text "Cancel" ]

                      else
                        button [ id "reset", onClick (actions.run "reset") ] [ icon "rotate-ccw", text "Reset" ]
                    ]
                , fieldset [ id "files" ]
                    (legend [ class "sr" ] [ text "Select synthetic files" ]
                        :: List.map2 file Command.files sizes
                    )
                , div [ class "row method" ]
                    [ Html.b [] [ text "Method" ]
                    , div [ attribute "role" "group", attribute "aria-label" "Archive method" ]
                        [ method Lzma2, method Copy ]
                    ]
                , button
                    [ id "create", disabled (not ready || List.isEmpty lab.selection.files), onClick (actions.run "create") ]
                    [ icon "archive", text "Create archive" ]
                ]
            , div [ class "result" ] [ result ]
            ]
        , div [ class "terminal" ]
            [ div [ class "row" ]
                [ Html.b [] [ icon "terminal", text "Demo terminal" ]
                , span [ id "state" ] [ text state ]
                , span [ id "exit" ] [ text (Maybe.withDefault "Running" (Maybe.map (\n -> "Exit " ++ String.fromInt n) lab.status)) ]
                ]
            , prompt
            , Html.pre [ class "sr", id "text", attribute "aria-live" "polite" ]
                [ text (String.join "\n" ((Prompt.prefix ++ lab.invocation) :: lab.lines)) ]
            , p []
                [ text "At "
                , Html.code [] [ text (String.trimRight Prompt.prefix) ]
                , text " try "
                , Html.code [] [ text "create -1 sample.7z notes.txt" ]
                , text " or "
                , Html.code [] [ text "help" ]
                , text ". Create uses LZMA2 level 1. Only the three sample files are available."
                ]
            ]
        ]


methodName : Method -> String
methodName method =
    case method of
        Lzma2 ->
            "LZMA2"

        Copy ->
            "Copy"


icon : String -> Html msg
icon name =
    span [ class ("icon icon-" ++ name), attribute "aria-hidden" "true" ] []


bytes : Int -> String
bytes size =
    let
        digits : String
        digits =
            String.fromInt size
    in
    if size < 1000 then
        digits ++ " B"

    else
        String.dropRight 3 digits ++ "," ++ String.right 3 digits ++ " B"


archive : Actions msg -> List Int -> Bool -> Report -> Html msg
archive actions sizes changed report =
    let
        ( kind, verdict ) =
            case report.verdict of
                Verified ->
                    ( "ok", "Verified" )

                ChecksumError ->
                    ( "bad", "CRC mismatch" )

                ReadError ->
                    ( "bad", "Read failed" )

                Unchecked ->
                    ( "wait"
                    , if report.damaged then
                        "Bit flipped"

                      else
                        "Unchecked"
                    )

        inputSize : Int
        inputSize =
            List.map2
                (\name size ->
                    if List.member name report.source.files then
                        size

                    else
                        0
                )
                Command.files
                sizes
                |> List.sum

        ratio : Float
        ratio =
            100 * toFloat report.size / toFloat inputSize

        tenths : Int
        tenths =
            round (10 * abs (100 - ratio))

        difference : String
        difference =
            String.fromInt (tenths // 10)
                ++ "."
                ++ String.fromInt (modBy 10 tenths)
                ++ (if ratio > 100 then
                        "% larger"

                    else
                        "% smaller"
                   )

        control : String -> String -> String -> Html msg
        control command symbol caption =
            button [ id command, disabled changed, onClick (actions.run command) ]
                [ icon symbol, span [] [ text caption ] ]
    in
    div [ class "report" ]
        [ div [ class "row" ]
            [ h2 [] [ text "sample.7z" ]
            , span [ id "verdict", attribute "role" "status", attribute "data-kind" kind ] [ text verdict ]
            ]
        , div [ class "graphic" ]
            [ div [ class "stack", attribute "aria-hidden" "true" ] []
            , div [ class "numbers" ]
                [ div [ id "method" ] [ text (methodName report.source.method) ]
                , output [ id "size" ] [ text (bytes report.size) ]
                , div [ id "ratio" ] [ text difference ]
                ]
            ]
        , div [ class "bar" ] [ span [ style "width" (String.fromFloat (min 100 ratio) ++ "%") ] [] ]
        , div [ class "row", id "summary" ] [ text (bytes inputSize ++ " input  →  " ++ bytes report.size ++ " archive") ]
        , div [ id "actions" ]
            [ control "inspect" "files" "Inspect"
            , control "verify" "shield-check" "Verify"
            , control "flip"
                "zap"
                (if report.damaged then
                    "Undo flip"

                 else
                    "Flip bit"
                )
            ]
        ]
