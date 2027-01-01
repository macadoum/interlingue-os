module Sites exposing (..)

import Data exposing (at, num)
import Html exposing (..)
import Html.Attributes as A
import Html.Events as H



-- All routes live in the desktop. They never become real browser URLs.


roots =
    String.words "portal gazette meteo via museo cucina library lex shop"


cities =
    String.words "central marina montes"


articles =
    String.words "gazette/sala gazette/rail gazette/nuit"


works =
    String.words "museo/porto museo/colines museo/luna"


recipes =
    String.words "cucina/pan cucina/supe cucina/torta"


catalog =
    roots ++ articles ++ List.map ((++) "meteo/") cities ++ works ++ recipes ++ [ "library/viage" ]


root path =
    at 0 (String.split "/" path)


hosts =
    List.map2 Tuple.pair roots (String.words "portale gazette meteo via museo cucina biblioteca dictionarium butica")


lookup key pairs =
    List.filter (Tuple.first >> (==) key) pairs |> List.head |> Maybe.map Tuple.second |> Maybe.withDefault key


address route =
    let
        site =
            root route
    in
    if List.member site roots then
        "ie://" ++ lookup site hosts ++ ".ie" ++ String.dropLeft (String.length site) route

    else
        route


parse input =
    let
        raw =
            String.trim input |> String.toLower

        body =
            if String.startsWith "ie://" raw then
                String.dropLeft 5 raw

            else
                raw

        host =
            root body

        code =
            if String.endsWith ".ie" host then
                String.dropRight 3 host

            else
                host

        site =
            lookup code (List.map (\( a, b ) -> ( b, a )) hosts)

        tail =
            String.dropLeft (String.length host) body
    in
    if List.member site roots then
        site
            ++ (if tail == "/" then
                    ""

                else
                    tail
               )

    else
        raw


routeTitle tr route =
    let
        parts =
            String.split "/" route

        site =
            at 0 parts

        dest =
            at 1 parts
    in
    if List.member route roots then
        tr route

    else if List.member route catalog then
        tr site ++ " · " ++ tr ("page." ++ dest)

    else if validTrain parts then
        tr "via" ++ " · " ++ tr ("page." ++ dest) ++ " – " ++ tr ("page." ++ at 2 parts)

    else
        route


validTrain parts =
    case parts of
        [ "via", a, b ] ->
            List.member a cities && List.member b cities && a /= b

        _ ->
            False


matches tr query route =
    String.contains (String.toLower query) (String.toLower (String.join " " [ routeTitle tr route, address route, tr ("intro." ++ root route), tr ("copy." ++ at 1 (String.split "/" route)) ]))


symbol site =
    lookup site (List.map2 Tuple.pair roots (String.words "⌂ ✒ ☀ ▤ ◈ ♨ ▥ Aa ▱"))


view tr go change fromCity toCity route =
    let
        site =
            root route

        parts =
            String.split "/" route

        sub =
            at 1 parts

        link key name =
            button [ H.onClick (go key), A.attribute "data-route" key ] [ text name ]

        textKey key =
            text (tr key)

        cityName s =
            tr ("page." ++ s)

        headerBar =
            header [] [ link site (tr site), small [] [ textKey ("intro." ++ site) ] ]

        imageOf id =
            img [ A.src ("vistas.svg#" ++ id), A.alt "" ] []

        tiles xs =
            div [ A.class "siteTiles" ]
                (List.map
                    (\key ->
                        let
                            slug =
                                at 1 (String.split "/" key)
                        in
                        button [ H.onClick (go key), A.attribute "data-route" key ]
                            [ imageOf slug, strong [] [ textKey ("page." ++ slug) ], small [] [ textKey ("tag." ++ slug) ] ]
                    )
                    xs
                )

        group xs =
            if List.member route xs then
                [ div [ A.class "siteArticle" ] [ imageOf sub, article [] [ small [] [ textKey ("tag." ++ sub) ], h2 [] [ textKey ("page." ++ sub) ], p [] [ textKey ("copy." ++ sub) ], link site ("← " ++ tr site) ] ] ]

            else
                [ tiles xs ]

        weather town =
            let
                data =
                    case town of
                        "marina" ->
                            [ ( "☀", 23 ), ( "☀", 24 ), ( "⛅", 21 ), ( "☂", 18 ) ]

                        "montes" ->
                            [ ( "☂", 8 ), ( "☁", 11 ), ( "☀", 14 ), ( "☀", 15 ) ]

                        _ ->
                            [ ( "⛅", 17 ), ( "☁", 16 ), ( "☂", 15 ), ( "☀", 19 ) ]

                day i ( glyph, temp ) =
                    div [] [ small [] [ textKey ("forecast" ++ num i) ], strong [] [ text glyph ], text (num temp ++ " °C") ]
            in
            [ nav [] (List.map (\s -> link ("meteo/" ++ s) (cityName s)) cities)
            , div [ A.class "sky" ] [ imageOf town, div [] [ strong [] [ text (cityName town) ], span [] [ text (num (Tuple.second (Maybe.withDefault ( "", 0 ) (List.head data))) ++ " °C") ], textKey ("wind." ++ town) ] ]
            , div [ A.class "forecast" ] (List.indexedMap day data)
            ]

        station k current =
            label [] [ textKey k, select [ A.attribute "aria-label" (tr k), H.onInput (change k) ] (List.map (\s -> option [ A.selected (s == current), A.value s ] [ text (cityName s) ]) cities) ]

        trainSchedule =
            let
                a =
                    at 1 parts

                b =
                    at 2 parts

                minutes =
                    if not (List.member "central" [ a, b ]) then
                        105

                    else if List.member "montes" [ a, b ] then
                        65

                    else
                        40

                time n =
                    String.padLeft 2 '0' (num (n // 60)) ++ ":" ++ String.padLeft 2 '0' (num (modBy 60 n))

                service i n =
                    trNode [ "R " ++ num (201 + 2 * i), time n, time (n + minutes), num (1 + modBy 4 (i + minutes)), num (minutes // 5) ++ " €" ]

                trNode items =
                    Html.tr [] (List.map (\s -> td [] [ text s ]) items)
            in
            [ div [ A.class "railForm" ]
                [ station "fromCity" fromCity
                , station "toCity" toCity
                , button [ A.disabled (fromCity == toCity), H.onClick (go ("via/" ++ fromCity ++ "/" ++ toCity)), A.attribute "data-route" "schedule" ] [ textKey "browser.search" ]
                ]
            , if fromCity == toCity then
                p [] [ textKey "differentCities" ]

              else
                text ""
            , if validTrain parts then
                div [ A.class "schedule" ]
                    [ h3 [] [ text (cityName a ++ " → " ++ cityName b ++ " · " ++ num minutes ++ " min") ]
                    , table [] [ thead [] [ trNode (List.map tr [ "trainNo", "depart", "arrive", "platform", "fare" ]) ], tbody [] (List.indexedMap service [ 395, 510, 735, 977, 1120 ]) ]
                    ]

              else
                div [ A.class "trainCover" ] [ imageOf "rail", strong [] [ textKey "railIntro" ] ]
            ]
    in
    div [ A.class ("localSite site-" ++ site) ]
        (headerBar
            :: (case site of
                    "portal" ->
                        [ div [ A.class "portalLead" ] [ imageOf "sala", div [] [ small [] [ textKey "news" ], h2 [] [ textKey "page.sala" ], p [] [ textKey "story" ], link "library" (tr "library" ++ " →") ] ], div [ A.class "portalLinks" ] (List.map (\k -> button [ H.onClick (go k), A.attribute "data-route" k ] [ span [] [ text (symbol k) ], strong [] [ textKey k ], small [] [ textKey ("intro." ++ k) ] ]) (List.take 5 (List.drop 1 roots))) ]

                    "gazette" ->
                        group articles

                    "meteo" ->
                        weather
                            (if List.member sub cities then
                                sub

                             else
                                "central"
                            )

                    "via" ->
                        trainSchedule

                    "museo" ->
                        group works

                    "cucina" ->
                        group recipes

                    _ ->
                        []
               )
        )
