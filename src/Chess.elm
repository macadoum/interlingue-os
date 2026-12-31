module Chess exposing (..)

import Array exposing (Array)
import Data exposing (at, num)
import Html exposing (..)
import Html.Attributes as A
import Html.Events as H



-- a8 = 0. Positive pieces are white. The absolute value indexes the piece table.


type alias Position =
    { board : Array Int, turn : Int, rights : List Int, ep : Int, quiet : Int }


type alias Move =
    ( Int, Int, Int )


type alias Model =
    { pos : Position, human : Int, selected : Int, inspected : Int, history : List ( Position, Move ), promotion : Maybe Int, hint : Int, hard : Bool, moves : List Move, result : String }


type Action
    = Click Int
    | Promote Int
    | Restart Int
    | Undo
    | Suggest
    | Reply
    | Level


initial =
    let
        back =
            [ 4, 2, 3, 5, 6, 3, 2, 4 ]
    in
    Position (Array.fromList (List.map negate back ++ List.repeat 8 -1 ++ List.repeat 32 0 ++ List.repeat 8 1 ++ back)) 1 [ 0, 7, 56, 63 ] -1 0


start human hard =
    Model initial human -1 (6 * human) [] Nothing -1 hard (legal initial) ""


squares =
    List.range 0 63


file =
    modBy 8


row i =
    i // 8


coord i =
    at (file i) (String.words "a b c d e f g h") ++ num (8 - row i)


piece p =
    at (abs p - 1) (String.words "pawn knight bishop rook queen king")


side p =
    if p > 0 then
        "whites"

    else
        "blacks"


glyph p =
    if p == 0 then
        ""

    else
        at (abs p - 1)
            (String.words
                (if p > 0 then
                    "♙ ♘ ♗ ♖ ♕ ♔"

                 else
                    "♟ ♞ ♝ ♜ ♛ ♚"
                )
            )


get pos i =
    Array.get i pos.board |> Maybe.withDefault 0


ortho =
    [ ( 1, 0 ), ( -1, 0 ), ( 0, 1 ), ( 0, -1 ) ]


diags =
    [ ( 1, 1 ), ( 1, -1 ), ( -1, 1 ), ( -1, -1 ) ]


knights =
    [ ( 1, 2 ), ( 2, 1 ), ( -1, 2 ), ( -2, 1 ), ( 1, -2 ), ( 2, -1 ), ( -1, -2 ), ( -2, -1 ) ]


directions =
    ortho ++ diags


offset i ( x, y ) =
    let
        u =
            file i + x

        v =
            row i + y
    in
    if u < 0 || u > 7 || v < 0 || v > 7 then
        -1

    else
        u + 8 * v


king pos c =
    List.filter (\i -> get pos i == 6 * c) squares |> List.head |> Maybe.withDefault -1



-- Attack detection is independent of whose turn it is, including pinned pieces.


attacked pos c i =
    let
        has kind d =
            get pos (offset i d) == c * kind

        ray kind d j =
            let
                k =
                    offset j d

                v =
                    get pos k
            in
            if k < 0 then
                False

            else if v == 0 then
                ray kind d k

            else
                v == c * kind || v == c * 5
    in
    has 1 ( 1, c )
        || has 1 ( -1, c )
        || List.any (has 2) knights
        || List.any (has 6) directions
        || List.any (\d -> ray 3 d i) diags
        || List.any (\d -> ray 4 d i) ortho


check pos c =
    attacked pos -c (king pos c)


castle pos i sign =
    let
        corner =
            if sign > 0 then
                i + 3

            else
                i - 4

        c =
            pos.turn

        empty j =
            get pos (i + j * sign) == 0
    in
    if List.member corner pos.rights && get pos corner == 4 * c && empty 1 && empty 2 && (sign > 0 || empty 3) && not (attacked pos -c i) && not (attacked pos -c (i + sign)) then
        [ ( i, i + sign * 2, 0 ) ]

    else
        []


pseudo pos i =
    let
        c =
            pos.turn

        kind =
            get pos i * c

        go j =
            if j < 0 || get pos j * c > 0 then
                []

            else
                [ ( i, j, 0 ) ]

        ray d square =
            let
                j =
                    offset square d
            in
            if j < 0 || get pos j * c > 0 then
                []

            else if get pos j == 0 then
                ( i, j, 0 ) :: ray d j

            else
                [ ( i, j, 0 ) ]

        slide ds =
            List.concatMap (\d -> ray d i) ds

        pawn j =
            if row j == 0 || row j == 7 then
                List.map (\p -> ( i, j, p )) [ 5, 4, 3, 2 ]

            else
                go j

        take d =
            let
                j =
                    offset i ( d, -c )
            in
            if j >= 0 && (get pos j * c < 0 || j == pos.ep) then
                pawn j

            else
                []

        advance =
            i - 8 * c
    in
    case kind of
        1 ->
            take -1
                ++ take 1
                ++ (if get pos advance == 0 then
                        pawn advance
                            ++ (if
                                    row i
                                        == (if c == 1 then
                                                6

                                            else
                                                1
                                           )
                                        && get pos (i - 16 * c)
                                        == 0
                                then
                                    go (i - 16 * c)

                                else
                                    []
                               )

                    else
                        []
                   )

        2 ->
            List.concatMap (offset i >> go) knights

        3 ->
            slide diags

        4 ->
            slide ortho

        5 ->
            slide directions

        6 ->
            List.concatMap (offset i >> go) directions
                ++ (if
                        i
                            == (if c == 1 then
                                    60

                                else
                                    4
                               )
                    then
                        castle pos i 1 ++ castle pos i -1

                    else
                        []
                   )

        _ ->
            []


play pos ( i, j, promo ) =
    let
        c =
            pos.turn

        v =
            get pos i

        pawn =
            abs v == 1

        kingMove =
            abs v == 6

        clear =
            Array.set i 0 pos.board

        board =
            if pawn && j == pos.ep then
                Array.set (j + 8 * c) 0 clear

            else if kingMove && abs (j - i) == 2 then
                clear
                    |> Array.set
                        (if j > i then
                            i + 3

                         else
                            i - 4
                        )
                        0
                    |> Array.set ((i + j) // 2) (4 * c)

            else
                clear
    in
    Position
        (Array.set j
            (if promo > 0 then
                c * promo

             else
                v
            )
            board
        )
        -c
        (List.filter (\r -> r /= i && r /= j && not (kingMove && row r == row i)) pos.rights)
        (if pawn && abs (i - j) == 16 then
            (i + j) // 2

         else
            -1
        )
        (if pawn || get pos j /= 0 then
            0

         else
            pos.quiet + 1
        )


legal pos =
    squares |> List.concatMap (pseudo pos) |> List.filter (\mv -> not (check (play pos mv) pos.turn))


insufficient pos =
    let
        others =
            List.filter
                (\i ->
                    let
                        v =
                            abs (get pos i)
                    in
                    v > 0 && v < 6
                )
                squares

        colour i =
            modBy 2 (row i + file i)
    in
    case others of
        [] ->
            True

        [ i ] ->
            List.member (abs (get pos i)) [ 2, 3 ]

        i :: _ ->
            List.all (\j -> abs (get pos j) == 3 && colour i == colour j) others


epKey pos moves =
    if pos.ep >= 0 && List.any (\( i, j, _ ) -> j == pos.ep && abs (get pos i) == 1) moves then
        pos.ep

    else
        -1


outcome pos moves history =
    let
        same ( q, _ ) =
            pos.turn
                == q.turn
                && pos.rights
                == q.rights
                && pos.board
                == q.board
                && epKey pos moves
                == epKey q
                    (if q.ep < 0 then
                        []

                     else
                        legal q
                    )
    in
    if List.isEmpty moves then
        if check pos pos.turn then
            "mate"

        else
            "stalemate"

    else if insufficient pos then
        "materialDraw"

    else if pos.quiet >= 100 then
        "fiftyDraw"

    else if List.length (List.filter same (List.take pos.quiet history)) >= 2 then
        "repeatDraw"

    else
        ""



-- Two plies with material and development scores, stopping a losing line early.


value pos i =
    let
        v =
            get pos i

        p =
            abs v

        center =
            14 - abs (2 * file i - 7) - abs (2 * row i - 7)

        advance =
            if v > 0 then
                6 - row i

            else
                row i - 1

        cost =
            case p of
                1 ->
                    100 + center + advance * 4

                2 ->
                    310 + center * 3

                3 ->
                    330 + center

                4 ->
                    500

                5 ->
                    900 + center

                _ ->
                    if file i == 6 || file i == 2 then
                        25

                    else
                        0
    in
    if v == 0 then
        0

    else if v > 0 then
        cost

    else
        -cost


evaluate c pos =
    c * List.sum (List.map (value pos) squares)


best m =
    let
        c =
            m.pos.turn

        worst pos floor bestSoFar replies =
            case replies of
                [] ->
                    bestSoFar

                r :: rs ->
                    let
                        score =
                            evaluate c (play pos r)
                    in
                    if score <= floor then
                        score

                    else
                        worst pos floor (min bestSoFar score) rs

        try mv ( score, chosen ) =
            let
                after =
                    play m.pos mv

                replies =
                    legal after

                rating =
                    if List.isEmpty replies then
                        if check after -c then
                            100000

                        else
                            0

                    else if m.hard then
                        worst after score 100000 replies

                    else
                        evaluate c after
            in
            if rating > score then
                ( rating, Just mv )

            else
                ( score, chosen )
    in
    List.foldl try ( -100001, Nothing ) m.moves |> Tuple.second


thinking m =
    m.result == "" && m.human /= m.pos.turn


commit (( i, j, _ ) as mv) m =
    let
        pos =
            play m.pos mv

        moves =
            legal pos

        history =
            ( m.pos, mv ) :: m.history
    in
    { m
        | pos = pos
        , history = history
        , moves = moves
        , selected = -1
        , hint = -1
        , promotion = Nothing
        , result = outcome pos moves history
        , inspected =
            if m.human == m.pos.turn then
                get pos j

            else
                m.inspected
    }


canUndo m =
    List.any (\( p, _ ) -> p.turn == m.human) m.history


update action m =
    let
        undo hs =
            case hs of
                [] ->
                    m

                ( pos, ( i, _, _ ) ) :: rest ->
                    if pos.turn == m.human then
                        { m | pos = pos, history = rest, moves = legal pos, selected = -1, hint = -1, inspected = get pos i, promotion = Nothing, result = "" }

                    else
                        undo rest
    in
    case action of
        Restart c ->
            start c m.hard

        Level ->
            { m | hard = not m.hard, hint = -1 }

        Undo ->
            undo m.history

        Reply ->
            if thinking m then
                Maybe.map (\mv -> commit mv m) (best m) |> Maybe.withDefault m

            else
                m

        Suggest ->
            if thinking m || m.result /= "" then
                m

            else
                case best m of
                    Just ( i, j, _ ) ->
                        { m | selected = i, hint = j, inspected = get m.pos i, promotion = Nothing }

                    _ ->
                        m

        Promote p ->
            case m.promotion of
                Just j ->
                    if List.member ( m.selected, j, p ) m.moves then
                        commit ( m.selected, j, p ) m

                    else
                        m

                _ ->
                    m

        Click i ->
            let
                v =
                    get m.pos i

                selected =
                    if i /= m.selected && v * m.human > 0 && not (thinking m) && m.result == "" then
                        i

                    else
                        -1

                inspected =
                    if v == 0 then
                        m.inspected

                    else
                        v
            in
            if List.member ( m.selected, i, 0 ) m.moves then
                commit ( m.selected, i, 0 ) m

            else if List.member ( m.selected, i, 5 ) m.moves then
                { m | promotion = Just i }

            else
                { m | selected = selected, hint = -1, inspected = inspected, promotion = Nothing }


encode m =
    let
        code ( _, ( i, j, p ) ) =
            num (4096 * p + i * 64 + j)
    in
    String.join " " (num m.human :: Data.flag m.hard :: List.map code (List.reverse m.history))


restore raw =
    let
        replay s m =
            let
                n =
                    Data.int s

                mv =
                    ( modBy 64 (n // 64), modBy 64 n, n // 4096 )
            in
            if m.result == "" && List.member mv m.moves then
                commit mv m

            else
                m
    in
    case String.words raw of
        c :: h :: xs ->
            List.foldl replay
                (start
                    (if c == "-1" then
                        -1

                     else
                        1
                    )
                    (h == "1")
                )
                (List.take 600 xs)

        _ ->
            start 1 True


notation ( pos, ( i, j, p ) ) =
    let
        taken =
            get pos j /= 0 || (j == pos.ep && abs (get pos i) == 1)
    in
    if abs (get pos i) == 6 && abs (i - j) == 2 then
        if j > i then
            "0–0"

        else
            "0–0–0"

    else
        coord i
            ++ (if taken then
                    "×"

                else
                    "–"
               )
            ++ coord j
            ++ glyph (pos.turn * p)


status tr m =
    let
        result =
            case m.result of
                "" ->
                    String.join " · "
                        (List.filter ((/=) "")
                            [ tr (side m.pos.turn)
                            , if thinking m then
                                tr "thinking"

                              else
                                tr "yourTurn"
                            , if check m.pos m.pos.turn then
                                tr "checkChess"

                              else
                                ""
                            ]
                        )

                "mate" ->
                    tr "mate"
                        ++ " · "
                        ++ tr
                            (if m.pos.turn == m.human then
                                "defeat"

                             else
                                "victory"
                            )

                k ->
                    tr "drawChess" ++ " · " ++ tr k
    in
    if m.promotion /= Nothing then
        tr "promotion"

    else
        result


view tr send m =
    let
        checked =
            if check m.pos m.pos.turn then
                king m.pos m.pos.turn

            else
                -1

        last i =
            case m.history of
                ( _, ( a, b, _ ) ) :: _ ->
                    a == i || b == i

                [] ->
                    False

        cell i =
            let
                p =
                    get m.pos i

                name =
                    coord i
                        ++ (if p /= 0 then
                                " · " ++ tr (piece p) ++ " · " ++ tr (side p)

                            else
                                ""
                           )

                target =
                    List.any (\( a, b, _ ) -> a == m.selected && b == i) m.moves
            in
            button [ A.classList [ ( "sq", True ), ( "darkSq", modBy 2 (row i + file i) == 1 ), ( "whiteMan", p > 0 ), ( "picked", i == m.selected ), ( "lastMove", last i ), ( "inCheck", checked == i ), ( "legalMove", target ), ( "takePiece", target && p /= 0 ), ( "suggestion", m.hint == i ) ], A.title name, A.attribute "aria-label" name, A.attribute "data-coord" (coord i), A.attribute "data-figure" (glyph -p), H.onClick (send (Click i)) ] [ text (glyph p) ]

        label s =
            span [] [ text s ]

        order xs =
            if m.human == 1 then
                xs

            else
                List.reverse xs

        line y =
            label (num (8 - y)) :: List.map cell (order (List.range (y * 8) (y * 8 + 7)))
    in
    div [ A.class "chacBoard" ] (List.concatMap line (order (List.range 0 7)) ++ List.map label ("" :: order (String.words "a b c d e f g h")))


panel tr send m =
    let
        choice p =
            button [ H.onClick (send (Promote p)), A.title (tr (piece p)), A.attribute "aria-label" (tr (piece p)) ] [ text (glyph (p * m.human)) ]

        item index mv =
            span []
                [ text
                    ((if modBy 2 index == 0 then
                        num (index // 2 + 1) ++ ". "

                      else
                        ""
                     )
                        ++ notation mv
                    )
                ]

        count =
            List.length m.history

        offsetCount =
            max 0 (count - 6 - modBy 2 count)
    in
    div [ A.class "chessInfo" ]
        [ strong [ A.attribute "role" "status" ] [ text (status tr m) ]
        , if m.promotion /= Nothing then
            div [ A.class "promote" ] (List.map choice [ 5, 4, 3, 2 ])

          else if count == 0 then
            p [] [ text (tr "chessStart") ]

          else
            div [ A.class "moveLog", A.attribute "aria-label" (tr "moveLog") ] (List.indexedMap (\i mv -> item (offsetCount + i) mv) (List.reverse (List.take (count - offsetCount) m.history)))
        ]
