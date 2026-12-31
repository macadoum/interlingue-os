module Sheet exposing (address, coords, dimension, evaluate, shift)

import Data exposing (..)
import Dict
import Set


address x y =
    String.fromChar (Char.fromCode (65 + x)) ++ num (y + 1)


coords s =
    ( Maybe.withDefault -1 (String.uncons s |> Maybe.map (\( c, _ ) -> Char.toCode c - 65)), int (String.dropLeft 1 s) - 1 )


dimension k doc =
    get k doc
        |> fallback
            (if k == "cols" then
                "8"

             else
                "16"
            )
        |> int
        |> clamp 1
            (if k == "cols" then
                26

             else
                80
            )


valid doc x y =
    x >= 0 && y >= 0 && x < dimension "cols" doc && y < dimension "rows" doc


tokens s =
    let
        step c ( word, acc ) =
            if Char.isAlphaNum c || c == '.' then
                ( String.cons c word, acc )

            else
                ( ""
                , String.fromChar c
                    :: (if word == "" then
                            acc

                        else
                            word :: acc
                       )
                )

        ( first, rest ) =
            List.foldr step ( "", [] ) (String.toList s)
    in
    if first == "" then
        rest

    else
        first :: rest



-- Parse without evaluating code. Limit recursive references and reject cycles.


evaluate doc cell =
    let
        resolve budget seen ref =
            let
                raw =
                    String.trim (get ref doc)

                ( x, y ) =
                    coords ref
            in
            if budget < 1 || Set.member ref seen || Set.size seen > 24 || not (valid doc x y) || address x y /= ref then
                Nothing

            else if String.startsWith "=" raw then
                let
                    input =
                        String.dropLeft 1 raw |> String.toUpper |> String.replace " " "" |> tokens
                in
                if List.length input > 120 then
                    Nothing

                else
                    case expression (reference (budget // max 1 (List.length (List.filter (\tok -> String.any Char.isAlpha tok) input))) (Set.insert ref seen)) input of
                        Just ( v, [] ) ->
                            if isInfinite v || isNaN v then
                                Nothing

                            else
                                Just v

                        _ ->
                            Nothing

            else if raw == "" then
                Just 0

            else
                String.toFloat raw

        reference budget seen name args =
            if List.member name [ "SUM", "SUMMA", "AVERAGE", "MEDIE", "MIN", "MAX" ] then
                case args of
                    "(" :: start :: ":" :: end :: ")" :: rest ->
                        let
                            ( x, y ) =
                                coords start

                            ( u, v ) =
                                coords end

                            refs =
                                if valid doc x y && valid doc u v then
                                    List.concatMap (\j -> List.map (\i -> address i j) (List.range x u)) (List.range y v)

                                else
                                    []

                            filled =
                                List.filter (\k -> get k doc /= "") refs

                            values =
                                List.filterMap (resolve (budget // max 1 (List.length filled)) seen) filled
                        in
                        if refs == [] || List.length filled /= List.length values then
                            Nothing

                        else if List.member name [ "SUM", "SUMMA" ] then
                            Just ( List.sum values, rest )

                        else if values == [] then
                            Nothing

                        else if name == "MIN" then
                            Just ( Maybe.withDefault 0 (List.minimum values), rest )

                        else if name == "MAX" then
                            Just ( Maybe.withDefault 0 (List.maximum values), rest )

                        else
                            Just ( List.sum values / toFloat (List.length values), rest )

                    _ ->
                        Nothing

            else
                Maybe.map (\v -> ( v, args )) (resolve budget seen name)
    in
    if String.startsWith "=" (String.trim (get cell doc)) then
        case resolve 8192 Set.empty cell of
            Nothing ->
                "#ERR"

            Just v ->
                String.fromFloat
                    (if abs v < 1000000 then
                        toFloat (round (v * 1000000)) / 1000000

                     else
                        v
                    )

    else
        get cell doc


expression ref parts =
    term ref parts |> Maybe.andThen (more term ref [ "+", "-" ])


term ref parts =
    atom ref parts |> Maybe.andThen (more atom ref [ "*", "/" ])


more parse ref ops ( a, rest ) =
    case rest of
        op :: xs ->
            if List.member op ops then
                parse ref xs
                    |> Maybe.andThen
                        (\( b, tail ) ->
                            more parse
                                ref
                                ops
                                (case op of
                                    "+" ->
                                        ( a + b, tail )

                                    "-" ->
                                        ( a - b, tail )

                                    "*" ->
                                        ( a * b, tail )

                                    _ ->
                                        ( a / b, tail )
                                )
                        )

            else
                Just ( a, rest )

        [] ->
            Just ( a, [] )


atom ref parts =
    case parts of
        "(" :: xs ->
            case expression ref xs of
                Just ( n, ")" :: tail ) ->
                    Just ( n, tail )

                _ ->
                    Nothing

        "-" :: xs ->
            Maybe.map (\( v, rest ) -> ( -v, rest )) (atom ref xs)

        s :: xs ->
            case String.toFloat s of
                Just n ->
                    Just ( n, xs )

                Nothing ->
                    ref s xs

        [] ->
            Nothing


shift axis index delta doc =
    let
        new =
            dimension axis doc + delta

        move s =
            let
                ( x, y ) =
                    coords s

                coord =
                    if axis == "cols" then
                        x

                    else
                        y

                offset =
                    if coord >= index then
                        delta

                    else
                        0
            in
            if not (valid doc x y) || address x y /= s then
                s

            else if coord == index && delta < 0 then
                "#REF"

            else if axis == "cols" then
                address (x + offset) y

            else
                address x (y + offset)

        revise s =
            if String.startsWith "=" s then
                tokens (String.toUpper s) |> List.map move |> String.concat

            else
                s

        step k v acc =
            let
                name =
                    String.split ":" k

                first =
                    move (at 0 name)
            in
            if first == "#REF" then
                acc

            else
                Dict.insert (String.join ":" (first :: List.drop 1 name)) (revise v) acc
    in
    if
        new
            < 1
            || new
            > (if axis == "cols" then
                26

               else
                80
              )
    then
        doc

    else
        Dict.foldl step (Dict.insert axis (num new) Dict.empty) (Dict.remove axis doc)
