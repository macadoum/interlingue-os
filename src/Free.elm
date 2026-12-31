module Free exposing (..)

import Data exposing (at, num, replaceAt)
import Draw
import Html exposing (..)
import Html.Attributes as A
import Html.Events as H
import Json.Decode as D
import Json.Encode as E
import Study



-- First card of each pile is exposed. 0–7 columns, 8–11 cells, 12–15 foundations.


type alias Board =
    List (List Int)


type alias Pick =
    ( Int, Int )


type alias Move =
    ( Int, Int, Int )


type alias Model =
    { board : Board, initial : Int, seed : Int, selected : Int, source : Maybe Pick, history : List ( Move, Board ), notice : String, hint : Int }


type Action
    = Click Int Int
    | Undo
    | Restart
    | Shuffle
    | Hint
    | Finish


deal seed =
    let
        ( next, deck ) =
            Draw.shuffle seed (List.range 0 51)

        column n =
            List.indexedMap Tuple.pair deck |> List.filter (\( i, _ ) -> modBy 8 i == n) |> List.map Tuple.second |> List.reverse
    in
    Model (List.map column (List.range 0 7) ++ List.repeat 8 []) seed next (List.head deck |> Maybe.withDefault 0) Nothing [] "freeMove" -1


pile i board =
    List.drop i board |> List.head |> Maybe.withDefault []


score board =
    List.drop 12 board |> List.map List.length |> List.sum


fits upper lower =
    modBy 13 upper + 1 == modBy 13 lower && Study.colour upper /= Study.colour lower


ordered cards =
    List.map2 fits cards (List.drop 1 cards) |> List.all identity


capacity board dest =
    let
        empty i =
            List.isEmpty (pile i board)

        cells =
            List.length (List.filter empty (List.range 8 11))

        columns =
            List.length (List.filter (\i -> i /= dest && empty i) (List.range 0 7))
    in
    (1 + cells) * 2 ^ columns


legal board ( src, n, dest ) =
    let
        from =
            pile src board

        to =
            pile dest board

        group =
            List.take n from

        base =
            List.reverse group |> List.head |> Maybe.withDefault -1
    in
    src
        >= 0
        && src
        < 12
        && dest
        >= 0
        && dest
        < 16
        && src
        /= dest
        && n
        > 0
        && n
        <= List.length from
        && ordered group
        && (if dest >= 12 then
                n == 1 && base // 13 == dest - 12 && modBy 13 base == List.length to

            else if dest >= 8 then
                n == 1 && List.isEmpty to

            else
                n <= capacity board dest && (List.head to |> Maybe.map (fits base) |> Maybe.withDefault True)
           )


apply (( src, n, dest ) as move) m =
    let
        from =
            pile src m.board

        group =
            List.take n from

        next =
            m.board |> replaceAt src (List.drop n from) |> replaceAt dest (group ++ pile dest m.board)
    in
    { m
        | board = next
        , source = Nothing
        , hint = -1
        , notice =
            if score next == 52 then
                "victory"

            else
                "freeMove"
        , history = ( move, m.board ) :: m.history
        , selected = List.head group |> Maybe.withDefault m.selected
    }


suggest board =
    let
        options dest =
            List.range 0 11
                |> List.concatMap
                    (\src ->
                        let
                            size =
                                List.length (pile src board)

                            maxN =
                                if dest >= 8 then
                                    1

                                else
                                    size
                        in
                        List.range 1 maxN
                            |> List.filterMap
                                (\n ->
                                    if legal board ( src, n, dest ) && not (List.isEmpty (pile dest board) && (dest >= 8 && dest < 12 && src >= 8 || dest < 8 && src < 8 && n == size)) then
                                        Just ( src, n, dest )

                                    else
                                        Nothing
                                )
                    )

        search dests =
            case dests of
                [] ->
                    Nothing

                i :: rest ->
                    case options i of
                        [] ->
                            search rest

                        x :: _ ->
                            Just x
    in
    search (List.range 12 15 ++ List.range 0 7 ++ List.range 8 11)



-- Auto-finish is offered only when all remaining columns are already ordered by rank.


canFinish board =
    let
        ascending xs =
            List.map2 (\a b -> modBy 13 a <= modBy 13 b) xs (List.drop 1 xs) |> List.all identity
    in
    score board < 52 && List.all ascending (List.take 8 board)


finish m =
    case suggest m.board of
        Just (( _, _, dest ) as move) ->
            if dest >= 12 then
                finish (apply move m)

            else
                m

        Nothing ->
            m


update action m =
    case action of
        Shuffle ->
            deal m.seed

        Restart ->
            deal m.initial

        Finish ->
            if canFinish m.board then
                finish m

            else
                m

        Undo ->
            case m.history of
                [] ->
                    m

                ( _, board ) :: rest ->
                    { m | board = board, history = rest, notice = "freeMove", source = Nothing, hint = -1 }

        Hint ->
            case suggest m.board of
                Nothing ->
                    { m | notice = "noMove", source = Nothing, hint = -1 }

                Just ( src, n, dest ) ->
                    { m | source = Just ( src, n ), hint = dest, notice = "freePick", selected = List.head (List.drop (n - 1) (pile src m.board)) |> Maybe.withDefault m.selected }

        Click i depth ->
            let
                group =
                    List.take depth (pile i m.board)

                picked =
                    List.reverse group |> List.head

                current =
                    { m | selected = Maybe.withDefault m.selected picked, hint = -1 }

                choose =
                    if picked /= Nothing && i < 12 && ordered group then
                        { current | source = Just ( i, depth ), notice = "freePick" }

                    else
                        { current
                            | source = Nothing
                            , notice =
                                if score m.board == 52 then
                                    "victory"

                                else
                                    "freeBad"
                        }
            in
            case m.source of
                Nothing ->
                    choose

                Just ( src, n ) ->
                    if src == i && depth == n then
                        { current | source = Nothing, notice = "freeMove" }

                    else if src == i then
                        choose

                    else if legal m.board ( src, n, i ) then
                        apply ( src, n, i ) m

                    else if i < 12 && picked /= Nothing && ordered group then
                        choose

                    else
                        { current | notice = "freeBad" }


encode m =
    let
        move ( ( src, n, dest ), _ ) =
            E.int (src * 1024 + n * 16 + dest)
    in
    E.encode 0 (E.list identity (E.int m.initial :: List.map move (List.reverse m.history)))


restore seed raw =
    let
        replay code m =
            let
                move =
                    ( code // 1024, modBy 64 (code // 16), modBy 16 code )
            in
            if legal m.board move then
                apply move m

            else
                m
    in
    case D.decodeString (D.list D.int) raw of
        Ok (initial :: moves) ->
            if initial > 0 && initial < 2147483647 && List.length moves <= 5000 then
                List.foldl replay (deal initial) moves

            else
                deal seed

        _ ->
            deal seed


face id =
    let
        value =
            modBy 13 id + 1

        symbol =
            Study.symbol id

        pip ( x, y ) =
            span [ A.class "pip", A.style "left" (num x ++ "%"), A.style "top" (num y ++ "%") ] [ text symbol ]

        pair y =
            [ ( 24, y ), ( 76, y ) ]

        points =
            case value of
                1 ->
                    [ ( 50, 50 ) ]

                2 ->
                    [ ( 50, 15 ), ( 50, 85 ) ]

                3 ->
                    [ ( 50, 15 ), ( 50, 50 ), ( 50, 85 ) ]

                4 ->
                    pair 15 ++ pair 85

                5 ->
                    pair 15 ++ pair 85 ++ [ ( 50, 50 ) ]

                6 ->
                    pair 15 ++ pair 50 ++ pair 85

                7 ->
                    pair 15 ++ pair 50 ++ pair 85 ++ [ ( 50, 32 ) ]

                8 ->
                    pair 15 ++ pair 50 ++ pair 85 ++ [ ( 50, 32 ), ( 50, 68 ) ]

                9 ->
                    pair 10 ++ pair 37 ++ pair 63 ++ pair 90 ++ [ ( 50, 50 ) ]

                _ ->
                    pair 10 ++ pair 37 ++ pair 63 ++ pair 90 ++ [ ( 50, 23 ), ( 50, 77 ) ]
    in
    if value > 10 then
        img [ A.class "court", A.src ("court.svg#" ++ Study.rank id), A.alt "" ] []

    else
        span [ A.classList [ ( "pips", True ), ( "acePip", value == 1 ) ] ] (List.map pip points)


view tr send m =
    let
        marked i n =
            case m.source of
                Just ( src, count ) ->
                    src == i && n <= count

                Nothing ->
                    False

        target i =
            case m.source of
                Just ( src, count ) ->
                    legal m.board ( src, count, i )

                Nothing ->
                    False

        card i n id =
            let
                label =
                    tr (Study.rank id) ++ tr "cardOf" ++ String.toLower (tr (Study.suit id))

                glyph =
                    at (modBy 13 id) (String.words "A 2 3 4 5 6 7 8 9 10 V D R") ++ Study.symbol id
            in
            button [ A.classList [ ( "playing", True ), ( Study.colour id, True ), ( "picked", marked i n ), ( "target", n == 1 && target i ), ( "hinted", n == 1 && i == m.hint ) ], A.attribute "data-card" (num id), A.attribute "data-term" (Study.rank id), A.attribute "aria-label" label, A.title label, H.onClick (send (Click i n)) ] [ span [ A.class "corner" ] [ text glyph ], face id ]

        zone i =
            let
                xs =
                    pile i m.board

                slot =
                    i >= 8

                name =
                    tr
                        (if i >= 12 then
                            "foundation"

                         else if slot then
                            "freeSlot"

                         else
                            "column"
                        )
                        ++ " "
                        ++ (if i >= 12 then
                                tr (Study.suit ((i - 12) * 13))

                            else
                                num (modBy 8 i + 1)
                           )

                empty =
                    button [ A.attribute "aria-label" name, A.classList [ ( "freeEmpty", True ), ( "target", target i ), ( "hinted", i == m.hint ) ], H.onClick (send (Click i 0)) ]
                        [ text
                            (if i >= 12 then
                                Study.symbol ((i - 12) * 13)

                             else
                                "+"
                            )
                        ]
            in
            div
                [ A.class
                    (if slot then
                        "slot"

                     else
                        "cascade"
                    )
                , A.attribute "data-pile" (num i)
                , A.title name
                ]
                (case xs of
                    [] ->
                        [ empty ]

                    first :: _ ->
                        if slot then
                            [ card i 1 first ]

                        else
                            List.indexedMap (\j id -> card i (List.length xs - j) id) (List.reverse xs)
                )
    in
    div [ A.class "felt" ] [ div [ A.class "slotLabels" ] [ text (tr "freeSlot" ++ " × 4"), span [] [ text (tr "foundation" ++ " · " ++ num (score m.board) ++ "/52") ] ], div [ A.class "slots" ] (List.map zone (List.range 8 15)), div [ A.class "dealColumns" ] (List.map zone (List.range 0 7)) ]
