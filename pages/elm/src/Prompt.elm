module Prompt exposing (empty, feed, paste, position, prefix)

import LineEditor exposing (Editor)


prefix : String
prefix =
    "7z > "


empty : Editor
empty =
    LineEditor.init { limit = 96, historyLimit = 30 }


position : Int -> Editor -> { row : Int, column : Int }
position columns =
    LineEditor.position { columns = columns, prefix = String.length prefix }


feed : String -> Editor -> ( Editor, List String )
feed chunk =
    -- Preserve Ctrl+A and Ctrl+E as aliases for Home and End.
    chunk
        |> String.replace "\u{0001}" "\u{001B}[H"
        |> String.replace "\u{0005}" "\u{001B}[F"
        |> LineEditor.feed


paste : String -> Editor -> Editor
paste chunk =
    -- Keep filenames separate without turning pasted line breaks into Enter.
    chunk
        |> String.map
            (\c ->
                if List.member c [ '\n', '\u{000D}', '\t' ] then
                    ' '

                else
                    c
            )
        |> LineEditor.paste
