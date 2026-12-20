module Command exposing (Command(..), Method(..), Selection, files, parse)


type Command
    = Create Selection
    | Inspect
    | Verify
    | Flip
    | Reset
    | Help


type Method
    = Copy
    | Lzma2


type alias Selection =
    { method : Method, files : List String }


files : List String
files =
    [ "notes.txt", "readings.csv", "station.json" ]



-- @big_o {"function":"Command.parse","id":"lab_command","n":"input characters","m":"selected names","work":"characters and names scanned","model":"O(n+m)"}


parse : Selection -> String -> Result String Command
parse selection line =
    case String.words line of
        "copy" :: names ->
            create (Selection Copy names)

        "z7z" :: "copy" :: _ ->
            Err "Copy is a lab command. Try copy notes.txt without z7z."

        "z7z" :: rest ->
            parseCommand selection rest

        words ->
            parseCommand selection words



-- @big_o {"function":"Command.parseCommand","id":"lab_dispatch","n":"token characters","m":"selected names","work":"characters and names scanned","model":"O(n+m)"}


parseCommand : Selection -> List String -> Result String Command
parseCommand selection tokens =
    case tokens of
        [ "-h" ] ->
            Ok Help

        [ "--help" ] ->
            Ok Help

        [ verb ] ->
            case String.toLower verb of
                "create" ->
                    create selection

                "inspect" ->
                    Ok Inspect

                "verify" ->
                    Ok Verify

                "flip" ->
                    Ok Flip

                "reset" ->
                    Ok Reset

                "help" ->
                    Ok Help

                _ ->
                    Err "Enter a command. Try help."

        [ "list", "sample.7z" ] ->
            Ok Inspect

        [ "l", "sample.7z" ] ->
            Ok Inspect

        [ "test", "sample.7z" ] ->
            Ok Verify

        [ "t", "sample.7z" ] ->
            Ok Verify

        "create" :: args ->
            nativeCreate args

        "a" :: args ->
            nativeCreate args

        _ ->
            Err "Use sample.7z as the archive. Try help for command syntax."


unsupportedLevelZero : Result String Command
unsupportedLevelZero =
    Err "The lab does not support LZMA2 level 0. Use -1 or try copy notes.txt."



-- @big_o {"function":"Command.nativeCreate","id":"lab_create_args","n":"argument tokens","work":"tokens checked","model":"O(n)"}


nativeCreate : List String -> Result String Command
nativeCreate args =
    case args of
        "sample.7z" :: names ->
            create (Selection Lzma2 names)

        "-0" :: _ ->
            unsupportedLevelZero

        "-mx=0" :: _ ->
            unsupportedLevelZero

        "--level" :: "0" :: _ ->
            unsupportedLevelZero

        "--level" :: "1" :: "sample.7z" :: names ->
            create (Selection Lzma2 names)

        flag :: "sample.7z" :: names ->
            if List.member flag [ "-1", "-mx=1" ] then
                create (Selection Lzma2 names)

            else
                Err "Use -1, --level 1 or -mx=1."

        _ ->
            Err "Try create -1 sample.7z notes.txt."



-- @big_o {"function":"Command.create","id":"lab_create_files","n":"requested names","work":"name comparisons","model":"O(n)"}


create : Selection -> Result String Command
create selection =
    if List.isEmpty selection.files then
        Err "Select at least one source file."

    else if not (List.all (\name -> List.member name files) selection.files) then
        Err ("Use only these files: " ++ String.join ", " files)

    else
        let
            ordered : List String
            ordered =
                List.filter (\name -> List.member name selection.files) files
        in
        if List.length ordered /= List.length selection.files then
            Err "Specify each file only once."

        else
            Ok (Create { selection | files = ordered })
