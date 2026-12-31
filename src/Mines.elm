module Mines exposing (Model, Msg(..), Phase(..), cells, count, init, update)

import Draw
import Set exposing (Set)


type Phase
    = Ready
    | Playing
    | Won
    | Lost Int


type Msg
    = New String
    | Mark Int
    | Open Int Int
    | Toggle
    | Clock Int


type alias Model =
    { level : String, w : Int, h : Int, total : Int, bombs : Set Int, flags : Set Int, seen : Set Int, phase : Phase, marking : Bool, start : Int, seconds : Int, seed : Int }


init seed level =
    let
        ( w, h, n ) =
            case level of
                "expert" ->
                    ( 30, 16, 99 )

                "intermediate" ->
                    ( 16, 16, 40 )

                _ ->
                    ( 9, 9, 10 )
    in
    Model level w h n Set.empty Set.empty Set.empty Ready False 0 0 seed


cells m =
    List.range 0 (m.w * m.h - 1)


neighbors m i =
    let
        x =
            modBy m.w i

        y =
            i // m.w

        around limit a =
            List.range (max 0 (a - 1)) (min (limit - 1) (a + 1))
    in
    List.concatMap (\b -> List.map (\a -> b * m.w + a) (around m.w x)) (around m.h y) |> List.filter ((/=) i)


count m i =
    List.length (List.filter (\j -> Set.member j m.bombs) (neighbors m i))


expand m todo seen =
    case todo of
        [] ->
            seen

        i :: rest ->
            if Set.member i seen || Set.member i m.flags then
                expand m rest seen

            else
                expand m
                    (if count m i == 0 then
                        neighbors m i ++ rest

                     else
                        rest
                    )
                    (Set.insert i seen)


elapsed m now =
    max m.seconds ((now - m.start) // 1000)


update msg m =
    case msg of
        New level ->
            init m.seed level

        Clock now ->
            if m.phase == Playing then
                { m | seconds = elapsed m now }

            else
                m

        _ ->
            if m.phase /= Ready && m.phase /= Playing then
                m

            else
                case msg of
                    Toggle ->
                        { m | marking = not m.marking }

                    Mark i ->
                        if Set.member i m.seen then
                            m

                        else if Set.member i m.flags then
                            { m | flags = Set.remove i m.flags }

                        else
                            { m | flags = Set.insert i m.flags }

                    Open now i ->
                        if m.marking then
                            update (Mark i) m

                        else if Set.member i m.flags || Set.member i m.seen then
                            m

                        else if m.phase == Ready then
                            let
                                ( seed, order ) =
                                    Draw.shuffle m.seed (List.filter ((/=) i) (cells m))
                            in
                            update msg { m | phase = Playing, seed = seed, bombs = Set.fromList (List.take m.total order), start = now }

                        else if Set.member i m.bombs then
                            { m | phase = Lost i, seconds = elapsed m now }

                        else
                            let
                                seen =
                                    expand m [ i ] m.seen

                                won =
                                    Set.size seen == m.w * m.h - m.total
                            in
                            { m
                                | seen = seen
                                , seconds = elapsed m now
                                , phase =
                                    if won then
                                        Won

                                    else
                                        Playing
                                , flags =
                                    if won then
                                        m.bombs

                                    else
                                        m.flags
                            }

                    _ ->
                        m
