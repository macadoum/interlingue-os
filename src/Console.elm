module Console exposing (commands, complete, execute, path)

import Data exposing (at, num)
import Files as F
import String



-- The help page, completion and the dispatcher share a single vocabulary.


commands =
    String.words "help pwd ls cd tree find cat wc mkdir touch echo whoami date time history clear"


path fs dir =
    if dir == 0 then
        "/"

    else
        case F.get dir fs of
            Just f ->
                (if f.parent == 0 then
                    ""

                 else
                    path fs f.parent
                )
                    ++ "/"
                    ++ f.name

            Nothing ->
                "/"


resolve fs dir arg =
    let
        next name current =
            let
                step id =
                    if name == "" || name == "." then
                        Just id

                    else if id /= 0 && (F.get id fs |> Maybe.andThen .body) /= Nothing then
                        Nothing

                    else if name == ".." then
                        Just (F.get id fs |> Maybe.map .parent |> Maybe.withDefault 0)

                    else
                        F.named id name fs |> Maybe.map .id
            in
            Maybe.andThen step current
    in
    List.foldl next
        (Just
            (if String.startsWith "/" arg then
                0

             else
                dir
            )
        )
        (String.split "/" arg)


split raw =
    let
        word =
            String.words raw |> List.head |> Maybe.withDefault ""
    in
    ( String.toLower word, String.dropLeft (String.length word) raw |> String.trim |> String.replace "\"" "" )


label f =
    f.name
        ++ (if f.body == Nothing then
                "/"

            else
                ""
           )


complete fs dir input =
    let
        raw =
            String.trimLeft input

        ( verb, arg ) =
            split raw

        accepts s part =
            String.startsWith (String.toLower part) (String.toLower s)

        prefix =
            String.left (Maybe.withDefault -1 (List.maximum (String.indexes "/" arg)) + 1) arg

        partName =
            String.dropLeft (String.length prefix) arg

        children =
            resolve fs dir prefix |> Maybe.map (\id -> F.children id fs) |> Maybe.withDefault []
    in
    if not (String.contains " " raw) then
        List.filter (\s -> accepts s raw) commands

    else if verb == "help" then
        List.filter (\s -> accepts s arg) commands |> List.map ((++) "help ")

    else
        children
            |> List.filter (\f -> (verb /= "cd" || f.body == Nothing) && accepts f.name partName)
            |> List.map (\f -> verb ++ " " ++ prefix ++ label f)


execute env dir input =
    let
        ( verb, arg ) =
            split input

        fs =
            env.files

        tr =
            env.tr

        result output =
            { dest = dir, output = output, created = Nothing, ok = True }

        error k =
            { dest = dir, output = tr k, created = Nothing, ok = False }

        missing =
            error "cliMissing"

        wrong =
            error "cliWrong"

        help k =
            String.padRight 23 ' ' (tr ("syntax." ++ k)) ++ tr ("cli." ++ k)

        target =
            resolve fs dir arg

        isFolder id =
            id == 0 || (F.get id fs |> Maybe.andThen .body) == Nothing

        withDir action =
            case target of
                Nothing ->
                    missing

                Just id ->
                    if isFolder id then
                        action id

                    else
                        wrong

        read fn =
            case target |> Maybe.andThen (\id -> F.get id fs) of
                Just f ->
                    case env.read f of
                        Just body ->
                            result (fn body)

                        Nothing ->
                            wrong

                Nothing ->
                    missing

        listing lines =
            result
                (if List.isEmpty lines then
                    tr "none"

                 else
                    String.join "\n" lines
                )

        tree n id =
            if n > 24 then
                [ "…" ]

            else
                F.children id fs
                    |> List.concatMap
                        (\f ->
                            (String.repeat n "  " ++ "├─ " ++ label f)
                                :: (if f.body == Nothing then
                                        tree (n + 1) f.id

                                    else
                                        []
                                   )
                        )

        create body =
            let
                parts =
                    String.split "/" arg |> List.reverse

                name =
                    at 0 parts

                parent =
                    if List.length parts == 1 then
                        Just dir

                    else
                        resolve fs dir (String.dropRight (String.length name) arg)
            in
            case parent of
                Nothing ->
                    missing

                Just id ->
                    if not (isFolder id) || not (F.valid name) then
                        error "cliName"

                    else if F.named id name fs /= Nothing then
                        error "cliExists"

                    else
                        { dest = dir, output = tr "cliAdded" ++ " · " ++ name, created = Just (F.File (F.next fs) id name body), ok = True }
    in
    if not (List.member verb commands) then
        error "cliUnknown"

    else if arg /= "" && List.member verb [ "pwd", "date", "time", "history", "clear", "whoami" ] then
        error "cliArgs"

    else
        case verb of
            "help" ->
                if arg == "" then
                    listing (List.map help commands)

                else if List.member arg commands then
                    result (help arg)

                else
                    error "cliUnknown"

            "pwd" ->
                result (path fs dir)

            "ls" ->
                withDir (\id -> listing (List.map label (F.children id fs)))

            "cd" ->
                if arg == "" then
                    { dest = 0, output = "", created = Nothing, ok = True }

                else
                    withDir (\id -> { dest = id, output = "", created = Nothing, ok = True })

            "tree" ->
                withDir (\id -> listing (path fs id :: tree 0 id))

            "find" ->
                if arg == "" then
                    error "cliArgs"

                else
                    fs |> List.filter (\f -> String.contains (String.toLower arg) (String.toLower f.name)) |> List.map (\f -> path fs f.id) |> List.sort |> listing

            "cat" ->
                read identity

            "wc" ->
                read (\s -> num (List.length (String.words s)) ++ " " ++ tr "cliWords" ++ " · " ++ num (String.length s) ++ " " ++ tr "cliChars")

            "mkdir" ->
                create Nothing

            "touch" ->
                create (Just "")

            "echo" ->
                result arg

            "whoami" ->
                result env.user

            "date" ->
                result env.date

            "time" ->
                result env.clock

            "history" ->
                listing (List.indexedMap (\i s -> num (i + 1) ++ "  " ++ s) (List.reverse env.history))

            "clear" ->
                result ""

            _ ->
                error "cliUnknown"
