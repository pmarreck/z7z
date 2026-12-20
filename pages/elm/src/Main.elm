port module Main exposing (Model, Msg, main)

import Browser
import Command exposing (Method)
import Html exposing (Html, div, node, text)
import Html.Attributes exposing (attribute, id, property)
import Html.Events exposing (on)
import Json.Decode as D
import Json.Encode as E
import Lab exposing (Lab)
import LineEditor exposing (Editor)
import Prompt
import Workspace


port request : E.Value -> Cmd msg


port response : (D.Value -> msg) -> Sub msg


type Model
    = Unavailable String
    | Live Session


type alias Session =
    { lab : Lab
    , editor : Editor
    , sizes : List Int
    , columns : Int
    }


type Msg
    = Select Method
    | Toggle String
    | Run String
    | Cancel
    | Keys String
    | Paste String
    | Received D.Value
    | TerminalError String
    | Resize Int


main : Program D.Value Model Msg
main =
    Browser.element
        { init = init
        , subscriptions = \_ -> response Received
        , update = update
        , view = view
        }


init : D.Value -> ( Model, Cmd Msg )
init flags =
    case D.decodeValue (D.list D.int) flags of
        Ok sizes ->
            if List.length sizes == List.length Command.files && List.all (\n -> n > 0 && n <= 4096) sizes then
                let
                    ( lab, effect ) =
                        Lab.initial 0
                in
                ( Live { lab = lab, editor = Prompt.empty, sizes = sizes, columns = 32 }, send effect )

            else
                ( Unavailable "Invalid fixture sizes.", Cmd.none )

        Err _ ->
            ( Unavailable "Archive data is unavailable.", Cmd.none )


send : Maybe E.Value -> Cmd Msg
send effect =
    case effect of
        Nothing ->
            Cmd.none

        Just command ->
            request command


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case model of
        Unavailable _ ->
            ( model, Cmd.none )

        Live session ->
            let
                selection : Command.Selection
                selection =
                    session.lab.selection

                apply : ( Lab, Maybe E.Value ) -> ( Model, Cmd Msg )
                apply ( lab, effect ) =
                    ( Live { session | lab = lab }, send effect )

                edit : Editor -> ( Model, Cmd Msg )
                edit editor =
                    ( Live { session | editor = editor }, Cmd.none )
            in
            case msg of
                Select method ->
                    apply ( Lab.choose { selection | method = method } session.lab, Nothing )

                Toggle filename ->
                    let
                        files : List String
                        files =
                            if List.member filename selection.files then
                                List.filter ((/=) filename) selection.files

                            else
                                filename :: selection.files
                    in
                    apply ( Lab.choose { selection | files = files } session.lab, Nothing )

                Run invocation ->
                    execute invocation session

                Cancel ->
                    apply (Lab.cancel session.lab)

                Keys chunk ->
                    let
                        ( editor, lines ) =
                            Prompt.feed chunk session.editor
                    in
                    case lines of
                        [] ->
                            edit editor

                        [ line ] ->
                            execute line { session | editor = editor }

                        _ ->
                            execute "" { session | editor = Prompt.empty }

                Paste chunk ->
                    edit (Prompt.paste chunk session.editor)

                Resize columns ->
                    ( Live { session | columns = clamp 20 300 columns }, Cmd.none )

                Received value ->
                    apply ( Lab.receive value session.lab, Nothing )

                TerminalError reason ->
                    let
                        ( _, effect ) =
                            Lab.cancel session.lab
                    in
                    ( Unavailable reason, send effect )


execute : String -> Session -> ( Model, Cmd Msg )
execute invocation session =
    let
        ( lab, effect ) =
            Lab.submit invocation session.lab

        editor : Editor
        editor =
            if String.toLower (String.trim invocation) == "reset" then
                Prompt.empty

            else
                session.editor
    in
    ( Live { session | lab = lab, editor = editor }, send effect )


view : Model -> Html Msg
view model =
    case model of
        Unavailable reason ->
            div [ attribute "role" "alert" ] [ text reason ]

        Live session ->
            Workspace.view
                { method = Select, toggle = Toggle, run = Run, cancel = Cancel }
                session.sizes
                session.lab
                (terminal session)


terminal : Session -> Html Msg
terminal session =
    let
        snapshot : { text : String, cursor : Int }
        snapshot =
            LineEditor.snapshot session.editor

        position : { row : Int, column : Int }
        position =
            Prompt.position session.columns session.editor

        screen : E.Value
        screen =
            E.object
                [ ( "prefix", E.string Prompt.prefix )
                , ( "command", E.string session.lab.invocation )
                , ( "lines", E.list E.string session.lab.lines )
                , ( "input", E.string snapshot.text )
                , ( "row", E.int position.row )
                , ( "column", E.int position.column )
                , ( "columns", E.int session.columns )
                , ( "failed", E.bool (Maybe.withDefault 0 session.lab.status /= 0) )
                ]
    in
    node "archive-terminal"
        [ id "tty"
        , attribute "aria-label" "Archive demo prompt"
        , property "screen" screen
        , on "terminal-keys" (D.map Keys (D.field "detail" D.string))
        , on "terminal-paste" (D.map Paste (D.field "detail" D.string))
        , on "terminal-error" (D.map TerminalError (D.field "detail" D.string))
        , on "terminal-fit" (D.map Resize (D.field "detail" D.int))
        ]
        []
