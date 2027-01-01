module Learn exposing (..)

import Data exposing (..)
import Dict
import Lexicon exposing (Entry)
import Set


missions =
    List.indexedMap (\i ( apps, steps ) -> { id = num i, apps = String.words apps, steps = String.words steps })
        [ ( "display", "paper color light" )
        , ( "files", "folder rename move copy" )
        , ( "writer", "letter" )
        , ( "mail", "postMail" )
        , ( "web", "visit tab mark download" )
        , ( "panel", "keys mouse sound" )
        , ( "sheet", "number total" )
        , ( "forum", "topic reply" )
        , ( "chess freecell mines snake", "piece card play" )
        , ( "files bin", "trash bin restore" )
        ]


done d k =
    get ("step." ++ k) d == "1"


complete d mission =
    List.all (done d) mission.steps


xp d =
    int (get "xp" d)


award key amount d =
    if Dict.member ("earned." ++ key) d then
        d

    else
        set [ ( "earned." ++ key, num amount ), ( "xp", num (xp d + amount) ) ] d


step k d =
    if done d k then
        d

    else
        let
            next =
                award ("step." ++ k) 15 (set [ ( "step." ++ k, "1" ) ] d)
        in
        List.filter (complete next) missions |> List.foldl (\ms -> award ("mission." ++ ms.id) 50) next


seen d id =
    Dict.member ("earned.term." ++ id) d


discover id d =
    let
        history =
            id :: List.filter ((/=) id) (String.words (get "recent" d))
    in
    award ("term." ++ id) 2 (Dict.insert "recent" (String.join " " history) d)


rank d id =
    int (get ("rank." ++ id) d)


due day d id =
    seen d id && int (get ("due." ++ id) d) <= day


mastered d id =
    rank d id >= 3


answer day id correct d =
    let
        stage =
            if correct then
                min 4 (rank d id + 1)

            else
                0

        wait =
            at stage [ "0", "1", "3", "7", "14" ] |> int

        updated =
            set [ ( "rank." ++ id, num stage ), ( "due." ++ id, num (day + wait) ) ] (discover id d)
    in
    if correct && (not (seen d id) || due day d id) then
        award ("quiz." ++ id ++ "." ++ num stage) 10 updated

    else if correct then
        d

    else
        updated


matches day d filter e =
    case filter of
        "fav" ->
            get ("fav." ++ e.id) d == "1"

        "recent" ->
            seen d e.id

        "seenTerms" ->
            seen d e.id

        "mastered" ->
            mastered d e.id

        "due" ->
            due day d e.id

        _ ->
            True


symbols =
    Dict.fromList [ ( "desktop.mini", "−" ), ( "desktop.max", "□" ), ( "file.close", "×" ), ( "desktop.up", "↑" ), ( "browser.bookmark", "★" ), ( "browser.reload", "↻" ), ( "browser.search", "⚲" ), ( "desktop.bin", "♲" ), ( "desktop.bold", "𝐁" ), ( "desktop.italic", "𝐼" ), ( "desktop.sum", "Σ" ), ( "desktop.mail", "✉" ) ]


kinds =
    String.words "forwardQuiz functionQuiz interfaceQuiz word backQuiz"


pool kind ui terms =
    case kind of
        "functionQuiz" ->
            List.filter (\e -> Dict.member ("action." ++ e.id) ui) terms

        "interfaceQuiz" ->
            List.filter (\e -> Dict.member e.id symbols) terms

        "word" ->
            List.filter (\e -> String.length e.ie >= 3) terms

        _ ->
            terms


pick day d kind ui terms =
    let
        candidates =
            pool kind ui terms

        priority e =
            if due day d e.id then
                0

            else if not (seen d e.id) then
                1

            else
                2

        sorted =
            List.sortBy
                (\e ->
                    ( priority e
                    , if e.id == get "previousQuiz" d then
                        1

                      else
                        0
                    , int (get ("due." ++ e.id) d)
                    )
                )
                candidates
    in
    List.head sorted |> Maybe.map .id |> Maybe.withDefault ""


question kind lang ui terms e =
    let
        translation x =
            if lang == "en" then
                x.en

            else
                x.fr

        label x =
            if kind == "forwardQuiz" then
                translation x

            else
                x.ie

        prompt =
            case kind of
                "functionQuiz" ->
                    get ("action." ++ e.id) ui

                "interfaceQuiz" ->
                    get e.id symbols

                "word" ->
                    String.left 1 e.ie ++ String.repeat (String.length e.ie - 2) "·" ++ String.right 1 e.ie

                "backQuiz" ->
                    translation e

                _ ->
                    e.ie

        seed =
            List.foldl (\c n -> modBy 65521 (n * 31 + Char.toCode c)) 7 (String.toList e.id)

        sortKey s =
            List.foldl (\c n -> modBy 65521 (n * 31 + Char.toCode c)) seed (String.toList s)

        candidates =
            pool kind ui terms |> List.filter (\x -> x.ie /= e.ie && translation x /= translation e)

        local =
            candidates |> List.filter (\x -> x.domain == e.domain) |> List.map label |> Set.fromList

        others =
            candidates
                |> List.map label
                |> Set.fromList
                |> Set.toList
                |> List.sortBy
                    (\s ->
                        ( if Set.member s local then
                            0

                          else
                            1
                        , sortKey s
                        )
                    )
                |> List.take 3
    in
    { prompt = prompt, solution = label e, options = List.sortBy (String.reverse >> sortKey) (label e :: others) }



-- Practical exercises are opt-in. The same seven prompts rotate by UTC day.


practicals =
    [ ( "shapes", "paint" ), ( "sum", "sheet" ), ( "echo", "terminal" ), ( "weather", "web" ), ( "bold", "writer" ), ( "train", "web" ), ( "knight", "chess" ) ]


daily day =
    List.drop (modBy (List.length practicals) day) practicals |> List.head |> Maybe.withDefault ( "shapes", "paint" )


practiced k d =
    Dict.member ("earned.task." ++ k) d


dayDone day d =
    get "lastDaily" d == num day


finishTask day k d =
    let
        next =
            award ("task." ++ k) 10 d
    in
    if k == Tuple.first (daily day) && day > int (get "lastDaily" d) then
        set [ ( "lastDaily", num day ), ( "xp", num (xp next + 15) ) ] next

    else
        next


badges d =
    [ ( "artist", get "paintSaved" d == "1" )
    , ( "strategist", get "chessWon" d == "1" )
    , ( "collector", Dict.keys d |> List.filter (String.startsWith "earned.term.") |> List.length |> (\n -> n >= 100) )
    , ( "handsOn", List.filter (\( k, _ ) -> practiced k d) practicals |> List.length |> (\n -> n >= 3) )
    ]
