module Prompt exposing (Editor, Input, empty, feed, paste, position, snapshot)

{- Commands here use only printable ASCII, so one character is one cell.
   Keep this lab-specific until the shared editor is available to pin.
-}


type alias Input =
    { text : String, cursor : Int }


type Editor
    = Editing Input (List String) (List Input) String


empty : Editor
empty =
    Editing { text = "", cursor = 0 } [] [] ""


snapshot : Editor -> Input
snapshot (Editing input _ _ _) =
    input


position : Int -> Editor -> { row : Int, column : Int }
position columns editor =
    let
        cell : Int
        cell =
            5 + (snapshot editor).cursor
    in
    { row = cell // columns, column = modBy columns cell }


insert : String -> Input -> Input
insert chunk input =
    let
        added : String
        added =
            String.left 96 chunk
                |> String.filter (\c -> c >= ' ' && c <= '~')
                |> String.left (96 - String.length input.text)
    in
    { text = String.left input.cursor input.text ++ added ++ String.dropLeft input.cursor input.text
    , cursor = input.cursor + String.length added
    }


paste : String -> Editor -> Editor
paste chunk (Editing input prior next _) =
    let
        singleLine : String
        singleLine =
            String.left 96 chunk
                |> String.map
                    (\c ->
                        if List.member c [ '\n', '\u{000D}', '\t' ] then
                            ' '

                        else
                            c
                    )
    in
    Editing (insert singleLine input) prior next ""


feed : String -> Editor -> ( Editor, List String )
feed chunk editor =
    String.foldl step ( editor, [] ) chunk
        |> Tuple.mapSecond List.reverse


step : Char -> ( Editor, List String ) -> ( Editor, List String )
step char ( Editing input prior next prefix, submitted ) =
    let
        change : Input -> ( Editor, List String )
        change updated =
            ( Editing updated prior next "", submitted )

        length : Int
        length =
            String.length input.text

        move : Int -> ( Editor, List String )
        move n =
            change { input | cursor = clamp 0 length n }

        remove : Int -> ( Editor, List String )
        remove n =
            if n < 0 || n >= length then
                change input

            else
                change { text = String.left n input.text ++ String.dropLeft (n + 1) input.text, cursor = n }

        key : String
        key =
            prefix ++ String.fromChar char
    in
    case key of
        "\u{001B}[A" ->
            case prior of
                line :: rest ->
                    ( Editing { text = line, cursor = String.length line } rest (input :: next) "", submitted )

                [] ->
                    change input

        "\u{001B}[B" ->
            case next of
                draft :: rest ->
                    ( Editing draft (input.text :: prior) rest "", submitted )

                [] ->
                    change input

        "\u{001B}[D" ->
            move (input.cursor - 1)

        "\u{001B}[C" ->
            move (input.cursor + 1)

        "\u{001B}[3~" ->
            remove input.cursor

        "\u{0008}" ->
            remove (input.cursor - 1)

        "\u{007F}" ->
            remove (input.cursor - 1)

        _ ->
            if List.member key [ "\u{001B}", "\u{001B}[", "\u{001B}O" ] then
                ( Editing input prior next key, submitted )

            else if String.startsWith "\u{001B}[" prefix && char >= ' ' && char <= '?' then
                ( Editing input prior next (String.left 16 key), submitted )

            else if List.member key [ "\u{001B}[H", "\u{001B}OH", "\u{001B}[1~", "\u{0001}" ] then
                move 0

            else if List.member key [ "\u{001B}[F", "\u{001B}OF", "\u{001B}[4~", "\u{0005}" ] then
                move length

            else if char == '\u{000D}' || char == '\n' then
                let
                    history : List String
                    history =
                        if List.isEmpty next then
                            prior

                        else
                            List.map .text (List.drop 1 (List.reverse (input :: next))) ++ prior
                in
                ( Editing { text = "", cursor = 0 } (List.take 30 (input.text :: history)) [] "", input.text :: submitted )

            else if String.isEmpty prefix then
                change (insert key input)

            else
                change input
