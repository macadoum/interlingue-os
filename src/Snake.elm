module Snake exposing (Model, Msg(..), Phase(..), init, interval, size, update)

import Draw
import List


type Phase
    = Ready
    | Moving
    | Paused
    | Over
    | Full


type Msg
    = New
    | Turn String
    | Toggle
    | Suspend
    | Step


type alias Model =
    { body : List Int, food : Int, dir : Int, pending : Int, phase : Phase, score : Int, seed : Int }


size =
    20


init seed =
    Model [ 209, 208, 207, 206 ] 214 1 1 Ready 0 seed


interval m =
    toFloat (max 70 (210 - m.score * 7))


direction key =
    case key of
        "ArrowUp" ->
            -size

        "ArrowDown" ->
            size

        "ArrowLeft" ->
            -1

        "ArrowRight" ->
            1

        _ ->
            0


update msg m =
    case msg of
        New ->
            init m.seed

        Suspend ->
            if m.phase == Moving then
                { m | phase = Paused }

            else
                m

        Toggle ->
            case m.phase of
                Moving ->
                    update Suspend m

                Over ->
                    m

                Full ->
                    m

                _ ->
                    { m | phase = Moving }

        Turn key ->
            let
                d =
                    direction key
            in
            if d == 0 || d == -m.dir || (m.phase /= Moving && m.phase /= Ready) then
                m

            else
                { m | pending = d, phase = Moving }

        Step ->
            if m.phase /= Moving then
                m

            else
                let
                    head =
                        Maybe.withDefault 0 (List.head m.body)

                    dest =
                        head + m.pending

                    eats =
                        dest == m.food

                    rest =
                        if eats then
                            m.body

                        else
                            List.take (List.length m.body - 1) m.body

                    body =
                        dest :: rest

                    moved =
                        { m | body = body, dir = m.pending }
                in
                if dest < 0 || dest >= size * size || abs (modBy size dest - modBy size head) > 1 || List.member dest rest then
                    { m | phase = Over }

                else if eats then
                    let
                        ( seed, free ) =
                            Draw.shuffle m.seed (List.filter (\i -> not (List.member i body)) (List.range 0 (size * size - 1)))
                    in
                    { moved
                        | score = m.score + 1
                        , seed = seed
                        , food = Maybe.withDefault -1 (List.head free)
                        , phase =
                            if List.isEmpty free then
                                Full

                            else
                                Moving
                    }

                else
                    moved
