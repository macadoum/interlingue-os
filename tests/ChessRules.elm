port module ChessRules exposing (main)

import Array
import Chess as C
import Platform


port results : List ( String, Int ) -> Cmd msg


count n pos =
    if n == 0 then
        1

    else
        C.legal pos |> List.map (\mv -> count (n - 1) (C.play pos mv)) |> List.sum


position rows =
    let
        code char =
            List.indexedMap Tuple.pair (String.toList "kqrbnp.PNBRQK") |> List.filter (\( _, ch ) -> ch == char) |> List.head |> Maybe.map (\( i, _ ) -> i - 6) |> Maybe.withDefault 0
    in
    C.Position (Array.fromList (List.map code (String.toList (String.concat rows)))) 1 [] -1 0


run =
    let
        mid =
            position [ "r...k..r", "p.ppqpb.", "bn..pnp.", "...PN...", ".p..P...", "..N..Q.p", "PPPBBPPP", "R...K..R" ]

        both =
            { mid | rights = C.initial.rights }

        ep =
            List.foldl (\mv pos -> C.play pos mv) C.initial [ ( 52, 36, 0 ), ( 8, 16, 0 ), ( 36, 28, 0 ), ( 11, 27, 0 ) ]

        pin =
            position [ "k...r...", "........", "........", "...pP...", "........", "........", "........", "....K..." ]

        promo =
            position [ ".....k..", "P.......", "........", "........", "........", "........", "........", "....K..." ]

        stalemate =
            position [ "K.......", "..q.....", "..k.....", "........", "........", "........", "........", "........" ]

        mate =
            position [ "K.......", ".q......", "..k.....", "........", "........", "........", "........", "........" ]

        foolsMate =
            List.foldl C.commit (C.start 1 True) [ ( 53, 45, 0 ), ( 12, 28, 0 ), ( 54, 38, 0 ) ]

        repeat =
            List.foldl C.commit (C.start 1 True) (List.concat (List.repeat 2 [ ( 62, 45, 0 ), ( 6, 21, 0 ), ( 45, 62, 0 ), ( 21, 6, 0 ) ]))

        yes name ok =
            ( name
            , if ok then
                1

              else
                0
            )
    in
    [ ( "initial", count 3 C.initial )
    , ( "castling", count 2 both )
    , yes "en passant" (List.member ( 28, 19, 0 ) (C.legal ep) && C.get (C.play ep ( 28, 19, 0 )) 27 == 0)
    , yes "pin" (not (List.member ( 28, 19, 0 ) (C.legal { pin | ep = 19 })))
    , yes "promotion" (List.all (\p -> List.member ( 8, 0, p ) (C.legal promo) && C.get (C.play promo ( 8, 0, p )) 0 == p) [ 2, 3, 4, 5 ])
    , yes "stalemate" (C.outcome stalemate (C.legal stalemate) [] == "stalemate")
    , yes "computer wins" ((C.update C.Reply foolsMate).result == "mate")
    , yes "repetition" (repeat.result == "repeatDraw")
    , yes "mate" (C.outcome mate (C.legal mate) [] == "mate")
    ]


main : Program () () Never
main =
    Platform.worker { init = \_ -> ( (), results run ), subscriptions = \_ -> Sub.none, update = \_ _ -> ( (), Cmd.none ) }
