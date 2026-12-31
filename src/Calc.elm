module Calc exposing (..)


type alias Model =
    { screen : String, pending : Maybe ( Float, String ), fresh : Bool }


init =
    Model "0" Nothing True


run a op b =
    case op of
        "+" ->
            a + b

        "−" ->
            a - b

        "×" ->
            a * b

        _ ->
            a / b


press err k c =
    let
        start =
            if c.fresh then
                ""

            else
                c.screen

        num =
            Maybe.withDefault 0 (String.toFloat c.screen)

        result =
            case c.pending of
                Just ( a, op ) ->
                    if c.fresh then
                        a

                    else
                        run a op num

                Nothing ->
                    num

        show n =
            if abs n < 1000000 then
                String.fromFloat (toFloat (round (n * 1.0e10)) / 1.0e10)

            else
                String.fromFloat n
    in
    if k == "C" then
        init

    else if List.member k [ "+", "−", "×", "÷", "=" ] then
        if isInfinite result || isNaN result || c.screen == err then
            Model err Nothing True

        else
            Model (show result)
                (if k == "=" then
                    Nothing

                 else
                    Just ( result, k )
                )
                True

    else if k == "⌫" then
        { c
            | screen =
                if String.length start <= 1 || String.dropRight 1 start == "-" || start == err then
                    "0"

                else
                    String.dropRight 1 start
        }

    else if k == "±" then
        { c | screen = String.fromFloat -num, fresh = False }

    else if k == "." && String.contains "." start || String.length start >= 14 then
        c

    else
        { c
            | screen =
                if k == "." && start == "" then
                    "0."

                else if start == "0" && k /= "." then
                    k

                else
                    start ++ k
            , fresh = False
        }
