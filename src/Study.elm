module Study exposing (..)

import Data exposing (at, num)
import Draw
import Html exposing (..)
import Html.Attributes as A
import Html.Events as H


type alias Chess =
    { square : Int }


type alias Cards =
    { deck : List Int, selected : Int, seed : Int }


deal seed =
    let
        ( next, deck ) =
            Draw.shuffle seed (List.range 0 51)
    in
    Cards deck (List.head deck |> Maybe.withDefault 0) next


ranks =
    String.words "ace two three four five six seven eight nine ten jack cardQueen cardKing"


suits =
    String.words "hearts spades diamonds clubs"


rank id =
    at (modBy 13 id) ranks


suit id =
    at (id // 13) suits


symbol id =
    at (id // 13) (String.words "♥ ♠ ♦ ♣")


colour id =
    if modBy 2 (id // 13) == 0 then
        "redCard"

    else
        "blackCard"


piece i =
    let
        row =
            min (i // 8) (7 - i // 8)
    in
    case row of
        0 ->
            at (modBy 8 i) (String.words "rook knight bishop queen king bishop knight rook")

        1 ->
            "pawn"

        _ ->
            ""


side i =
    if i < 16 then
        "blacks"

    else
        "whites"


figurine i =
    let
        types =
            String.words "king queen rook bishop knight pawn"

        glyphs =
            if i < 16 then
                "♚ ♛ ♜ ♝ ♞ ♟"

            else
                "♔ ♕ ♖ ♗ ♘ ♙"
    in
    List.map2 Tuple.pair types (String.words glyphs) |> List.filter (Tuple.first >> (==) (piece i)) |> List.head |> Maybe.map Tuple.second |> Maybe.withDefault ""


coord i =
    at (modBy 8 i) (String.words "a b c d e f g h") ++ num (8 - i // 8)


chessboard tr pick selected =
    let
        cell i =
            let
                x =
                    modBy 8 i

                y =
                    i // 8

                description =
                    coord i ++ " · " ++ tr (piece i) ++ " · " ++ tr (side i)

                attrs =
                    [ A.classList [ ( "sq", True ), ( "darkSq", modBy 2 (x + y) == 1 ), ( "whiteMan", i >= 48 ), ( "picked", i == selected ) ] ]
            in
            if piece i == "" then
                div (A.title (coord i) :: attrs) []

            else
                button ([ A.title description, A.attribute "aria-label" description, H.onClick (pick i) ] ++ attrs) [ text (figurine i) ]

        labelAt s =
            span [] [ text s ]

        row y =
            labelAt (num (8 - y)) :: List.map cell (List.range (8 * y) (8 * y + 7))
    in
    div [ A.class "chacBoard" ] (List.concatMap row (List.range 0 7) ++ List.map labelAt ("" :: String.words "a b c d e f g h"))


table tr pick cards =
    let
        card id =
            let
                face =
                    at (modBy 13 id) (String.words "A 2 3 4 5 6 7 8 9 10 V D R")

                name =
                    tr (rank id) ++ tr "cardOf" ++ String.toLower (tr (suit id))
            in
            button [ A.classList [ ( "playing", True ), ( colour id, True ), ( "picked", id == cards.selected ) ], A.title name, A.attribute "aria-label" name, H.onClick (pick id) ] [ span [] [ text (face ++ symbol id) ], img [ A.src ("suits.svg#" ++ suit id), A.alt "" ] [] ]

        column n =
            div [ A.class "cascade" ] (List.indexedMap Tuple.pair cards.deck |> List.filter (\( i, _ ) -> modBy 8 i == n) |> List.map (Tuple.second >> card))

        slot n =
            div
                [ A.class "slot"
                , A.title
                    (tr
                        (if n < 4 then
                            "freeSlot"

                         else
                            "foundation"
                        )
                    )
                ]
                [ text
                    (if n < 4 then
                        ""

                     else
                        symbol ((n - 4) * 13)
                    )
                ]
    in
    div [ A.class "felt" ] [ div [ A.class "slotLabels" ] [ text (tr "freeSlot" ++ " × 4"), span [] [ text (tr "foundation" ++ " × 4") ] ], div [ A.class "slots" ] (List.map slot (List.range 0 7)), div [ A.class "dealColumns" ] (List.map column (List.range 0 7)) ]
