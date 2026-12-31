module Draw exposing (next, shuffle)

-- Park–Miller, initialised once per desktop session.


next seed =
    modBy 2147483647 (48271 * seed)


shuffle seed xs =
    let
        tag x ( s, items ) =
            let
                n =
                    next s
            in
            ( n, ( n, x ) :: items )

        ( final, pairs ) =
            List.foldl tag ( seed, [] ) xs
    in
    ( final, List.map Tuple.second (List.sortBy Tuple.first pairs) )
