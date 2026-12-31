module Writer exposing (format, render, revise, splice)

import Data exposing (..)
import Dict
import Html exposing (..)
import Html.Attributes as A


marks doc =
    unpackList (get "marks" doc) |> List.map unpack


setMarks xs doc =
    Dict.insert "marks" (packList (List.map pack xs)) doc


split mark =
    ( int (get "start" mark), int (get "end" mark) )



-- Positions are UTF-16 offsets, shared with the textarea selection.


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


revise body doc =
    let
        old =
            get "body" doc

        prefix =
            common 0 (String.toList old) (String.toList body)

        suffix =
            common 0 (String.toList (String.reverse (String.dropLeft prefix old))) (String.toList (String.reverse (String.dropLeft prefix body)))
    in
    splice prefix (String.length old - suffix) (String.slice prefix (String.length body - suffix) body) doc


format ( a, b ) k v doc =
    if a == b || List.member k [ "align", "list" ] then
        Dict.insert k v (setMarks (List.filter (\mark -> get "key" mark /= k) (marks doc)) doc)

    else
        setMarks (marks doc ++ [ Dict.fromList [ ( "start", num a ), ( "end", num b ), ( "key", k ), ( "value", v ) ] ]) doc


styles d =
    [ A.style "font-weight"
        (if get "bold" d == "1" then
            "bold"

         else
            "normal"
        )
    , A.style "font-style"
        (if get "italic" d == "1" then
            "italic"

         else
            "normal"
        )
    , A.style "text-decoration"
        (if get "underline" d == "1" then
            "underline"

         else
            "none"
        )
    , A.style "font-family" (fallback "Georgia" (get "font" d))
    , A.style "font-size" (fallback "18" (get "fontSize" d) ++ "px")
    , A.style "color" (fallback "#142642" (get "ink" d))
    ]


render doc =
    let
        body =
            get "body" doc

        ranges =
            marks doc

        cuts =
            List.sort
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
            span (styles (List.foldl apply doc ranges))
                [ text
                    (if get "list" doc == "1" then
                        String.replace "\n" "\n• " s

                     else
                        s
                    )
                ]
    in
    div [ A.class "paperDoc", A.style "text-align" (fallback "left" (get "align" doc)) ]
        (text
            (if get "list" doc == "1" then
                "• "

             else
                ""
            )
            :: List.map2 run cuts (List.drop 1 cuts)
        )
