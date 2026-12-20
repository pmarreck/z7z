module Lab exposing (Lab, Phase(..), Report, Verdict(..), cancel, choose, initial, receive, submit)

import Bitwise
import Command exposing (Command(..), Method(..), Selection)
import Json.Decode as D
import Json.Encode as E


type Phase
    = Loading
    | Running Command
    | Ready Report
    | Canceled
    | Failed String


type Verdict
    = Verified
    | ChecksumError
    | ReadError
    | Unchecked


type alias Report =
    { source : Selection
    , size : Int
    , damaged : Bool
    , verdict : Verdict
    }


type alias Lab =
    { selection : Selection
    , phase : Phase
    , serial : Int
    , invocation : String
    , lines : List String
    , status : Maybe Int
    }


defaults : Selection
defaults =
    { files = Command.files, method = Lzma2 }


initial : Int -> ( Lab, Maybe E.Value )
initial serial =
    request "reset"
        (Create defaults)
        { selection = defaults
        , phase = Loading
        , serial = serial
        , invocation = "create"
        , lines = [ "Loading archive engine..." ]
        , status = Nothing
        }


choose : Selection -> Lab -> Lab
choose selection lab =
    case lab.phase of
        Ready _ ->
            let
                ordered : List String
                ordered =
                    List.filter (\name -> List.member name selection.files) Command.files
            in
            { lab | selection = { selection | files = ordered } }

        _ ->
            lab


cancel : Lab -> ( Lab, Maybe E.Value )
cancel lab =
    request "cancel"
        Reset
        { lab | phase = Canceled, lines = [ "Canceled. Run reset to start again." ], status = Just 130 }


request : String -> Command -> Lab -> ( Lab, Maybe E.Value )
request action command lab =
    let
        selected : Selection
        selected =
            case command of
                Create source ->
                    source

                _ ->
                    lab.selection

        bit : Int -> String -> Int
        bit index filename =
            if List.member filename selected.files then
                Bitwise.shiftLeftBy index 1

            else
                0

        serial : Int
        serial =
            lab.serial + 1
    in
    ( { lab | serial = serial, selection = selected }
    , Just
        (E.object
            [ ( "id", E.int serial )
            , ( "action", E.string action )
            , ( "mask", E.int (List.sum (List.indexedMap bit Command.files)) )
            , ( "method"
              , E.int
                    (if selected.method == Copy then
                        0

                     else
                        1
                    )
              )
            ]
        )
    )


submit : String -> Lab -> ( Lab, Maybe E.Value )
submit input lab =
    case lab.phase of
        Loading ->
            whileBusy input lab

        Running _ ->
            whileBusy input lab

        _ ->
            dispatch input lab


whileBusy : String -> Lab -> ( Lab, Maybe E.Value )
whileBusy input lab =
    case Command.parse lab.selection input of
        Ok Reset ->
            initial lab.serial

        _ ->
            ( { lab | lines = [ "Working. Use reset to restart." ] }, Nothing )


dispatch : String -> Lab -> ( Lab, Maybe E.Value )
dispatch input lab =
    let
        echo : Lab
        echo =
            { lab | invocation = input }

        diagnostic : String -> ( Lab, Maybe E.Value )
        diagnostic message =
            ( { echo | lines = [ message ], status = Just 2 }, Nothing )
    in
    case Command.parse lab.selection input of
        Err reason ->
            diagnostic reason

        Ok Reset ->
            initial lab.serial

        Ok Help ->
            ( { echo
                | status = Just 0
                , lines =
                    [ "create -1 sample.7z notes.txt"
                    , "copy notes.txt station.json"
                    , "inspect  verify  flip  reset"
                    , "list sample.7z  test sample.7z"
                    ]
              }
            , Nothing
            )

        Ok command ->
            case lab.phase of
                Ready report ->
                    let
                        start : String -> ( Lab, Maybe E.Value )
                        start action =
                            request action command { echo | phase = Running command, status = Nothing, lines = [ "Working..." ] }

                        existing : String -> ( Lab, Maybe E.Value )
                        existing action =
                            if lab.selection == report.source then
                                start action

                            else
                                diagnostic "Create the archive first."
                    in
                    case command of
                        Create _ ->
                            start "create"

                        Inspect ->
                            existing "inspect"

                        Verify ->
                            existing "verify"

                        Flip ->
                            existing "flip"

                        _ ->
                            diagnostic "Invalid operation."

                _ ->
                    diagnostic "Run reset to start again."


receive : D.Value -> Lab -> Lab
receive value lab =
    case lab.phase of
        Loading ->
            decodeReply value (Create lab.selection) lab

        Running command ->
            decodeReply value command lab

        _ ->
            lab


failure : String -> Lab -> Lab
failure reason lab =
    { lab | phase = Failed reason, status = Just 1, lines = [ reason, "Run reset to start again." ] }


decodeReply : D.Value -> Command -> Lab -> Lab
decodeReply value command lab =
    case D.decodeValue (D.field "id" D.int) value of
        Err _ ->
            failure "Invalid reply ID." lab

        Ok id ->
            if id /= lab.serial then
                lab

            else
                case D.decodeValue (reply command lab) value of
                    Err _ ->
                        failure "Invalid archive engine reply." lab

                    Ok (Err reason) ->
                        failure reason lab

                    Ok (Ok ( report, extra )) ->
                        let
                            ( status, lines ) =
                                result command report extra
                        in
                        { lab | phase = Ready report, status = Just status, lines = lines }


reply : Command -> Lab -> D.Decoder (Result String ( Report, Int ))
reply command lab =
    D.field "kind" D.string
        |> D.andThen
            (\kind ->
                case kind of
                    "error" ->
                        D.map Err (D.field "message" D.string)

                    "result" ->
                        D.map2 Tuple.pair
                            (D.map3 (Report lab.selection)
                                (D.field "size" D.int)
                                (D.field "damaged" D.bool)
                                (D.field "result" D.int |> D.andThen verdict)
                            )
                            (D.field "detail" D.int)
                            |> D.andThen (validate command lab.phase)

                    _ ->
                        D.fail "unknown reply kind"
            )


validate : Command -> Phase -> ( Report, Int ) -> D.Decoder (Result String ( Report, Int ))
validate command phase ( report, extra ) =
    let
        correct : Bool
        correct =
            case command of
                Inspect ->
                    extra
                        == (if report.damaged then
                                0

                            else
                                List.length report.source.files
                           )

                Flip ->
                    extra >= 0 && extra < 256 && report.verdict == Unchecked

                Verify ->
                    report.verdict /= Unchecked && extra == 0

                Create _ ->
                    not report.damaged && extra == 0 && (phase == Loading) == (report.verdict /= Unchecked)

                _ ->
                    False
    in
    if report.size > 32 && report.size <= 16384 && correct && not (report.damaged && report.verdict == Verified) then
        D.succeed (Ok ( report, extra ))

    else
        D.fail "inconsistent archive results"


verdict : Int -> D.Decoder Verdict
verdict code =
    case code of
        1 ->
            D.succeed Verified

        0 ->
            D.succeed Unchecked

        _ ->
            if code == -1 then
                D.succeed ChecksumError

            else if code == -2 then
                D.succeed ReadError

            else
                D.fail "unknown verification result"


result : Command -> Report -> Int -> ( Int, List String )
result command report extra =
    case command of
        Inspect ->
            if extra == 0 then
                ( 1, [ "Header rejected." ] )

            else
                ( 0, (String.fromInt extra ++ " entries") :: report.source.files )

        Flip ->
            ( 0, [ "Byte 12 is now " ++ String.fromInt extra ++ ".", "Run verify to check the CRC." ] )

        _ ->
            let
                header : String
                header =
                    "sample.7z / "
                        ++ (if report.source.method == Copy then
                                "Copy"

                            else
                                "LZMA2"
                           )
                        ++ " / "
                        ++ String.fromInt report.size
                        ++ " B"
            in
            case report.verdict of
                Verified ->
                    ( 0, [ header, "CRC checks passed", "All names and bytes match." ] )

                ChecksumError ->
                    ( 1, [ header, "Start header CRC mismatch.", "Undo flip to repair." ] )

                ReadError ->
                    ( 1, [ header, "Cannot read archive." ] )

                Unchecked ->
                    ( 0, [ header, "Try inspect or verify." ] )
