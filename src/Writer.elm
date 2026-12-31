module Writer exposing (format, revise, runs, splice, styleAt)

import Data exposing (..)
import Dict
import Json.Encode as E
import Set


marks doc =
    unpackList (get "marks" doc) |> List.map unpack


setMarks xs doc =
    Dict.insert "marks" (packList (List.map pack xs)) doc


split mark =
    ( int (get "start" mark), int (get "end" mark) )



-- Offsets use UTF-16 like the browser selection.


splice start end inserted doc =
    let
        body =
            get "body" doc

        delta =
            String.length inserted - (end - start)

        shift mark =
            let
                ( a, b ) =
                    split mark

                x =
                    if a <= start then
                        a

                    else if a >= end then
                        a + delta

                    else
                        start

                y =
                    if b >= end then
                        b + delta

                    else if b <= start then
                        b

                    else
                        start + String.length inserted
            in
            if y <= x then
                Nothing

            else
                Just (set [ ( "start", num x ), ( "end", num y ) ] mark)
    in
    doc |> Dict.insert "body" (String.left start body ++ inserted ++ String.dropLeft end body) |> setMarks (List.filterMap shift (marks doc))


common n a b =
    case ( a, b ) of
        ( x :: xs, y :: ys ) ->
            if x == y then
                common (n + String.length (String.fromChar x)) xs ys

            else
                n

        _ ->
            n


revise pending cursor body doc =
    let
        old =
            get "body" doc

        prefix =
            min cursor (common 0 (String.toList old) (String.toList body))

        suffix =
            common 0 (String.toList (String.reverse (String.dropLeft prefix old))) (String.toList (String.reverse (String.dropLeft prefix body)))

        inserted =
            String.slice prefix (String.length body - suffix) body

        updated =
            splice prefix (String.length old - suffix) inserted doc

        end =
            prefix + String.length inserted

        extend k v d =
            if get k (styleAt prefix d) == v then
                d

            else
                let
                    ranges =
                        marks d

                    adjacent m =
                        get "key" m == k && get "value" m == v && int (get "end" m) == prefix
                in
                case List.filter adjacent ranges |> List.reverse |> List.head of
                    Just mark ->
                        setMarks (List.filter ((/=) mark) ranges ++ [ Dict.insert "end" (num end) mark ]) d

                    Nothing ->
                        format ( prefix, end ) k v d
    in
    if inserted == "" then
        updated

    else
        Dict.foldl extend updated pending


format ( first, last ) k v doc =
    let
        body =
            get "body" doc

        block =
            List.member k [ "align", "list" ]

        breaks =
            String.indexes "\n" body

        a =
            if block then
                (List.filter ((>) first) breaks |> List.maximum |> Maybe.withDefault -1) + 1

            else
                first

        b =
            if block then
                List.filter (\i -> i >= max first (last - 1)) breaks |> List.head |> Maybe.map ((+) 1) |> Maybe.withDefault (String.length body)

            else
                last

        remaining =
            List.filter (\mark -> get "key" mark /= k || int (get "start" mark) < a || int (get "end" mark) > b) (marks doc)
    in
    if a == b then
        doc

    else
        setMarks (remaining ++ [ Dict.fromList [ ( "start", num a ), ( "end", num b ), ( "key", k ), ( "value", v ) ] ]) doc


styleAt position doc =
    let
        apply mark d =
            let
                ( x, y ) =
                    split mark
            in
            if position >= x && position < y then
                Dict.insert (get "key" mark) (get "value" mark) d

            else
                d
    in
    List.foldl apply doc (marks doc)


runs doc =
    let
        body =
            get "body" doc

        ranges =
            marks doc

        cuts =
            Set.toList <|
                Set.fromList <|
                    (0
                        :: String.length body
                        :: List.concatMap
                            (\mark ->
                                let
                                    ( a, b ) =
                                        split mark
                                in
                                [ a, b ]
                            )
                            ranges
                    )

        run a b =
            let
                apply mark d =
                    let
                        ( x, y ) =
                            split mark
                    in
                    if a >= x && b <= y then
                        Dict.insert (get "key" mark) (get "value" mark) d

                    else
                        d

                s =
                    String.slice a b body
            in
            E.object [ ( "text", E.string s ), ( "style", E.dict identity E.string (Dict.filter (\k _ -> List.member k [ "bold", "italic", "underline", "strike", "font", "fontSize", "ink", "align", "list" ]) (List.foldl apply doc ranges)) ) ]
    in
    E.list identity
        (List.map2 run cuts (List.drop 1 cuts))
