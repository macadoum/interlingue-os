module Lexicon exposing (Entry, fold, key, matches)


type alias Entry =
    { id : String, ie : String, fr : String, en : String, status : String, domain : String, context : String, sample : String, definition : String, variants : String, version : String, proof : List { url : String, label : String } }


key e =
    if String.startsWith "desktop." e.id then
        String.dropLeft 8 e.id

    else
        e.id


fold s =
    List.foldl (\( a, b ) -> String.replace a b) (String.toLower s) [ ( "á", "a" ), ( "é", "e" ), ( "ó", "o" ), ( "í", "i" ), ( "ú", "u" ), ( "è", "e" ), ( "ê", "e" ), ( "à", "a" ), ( "ç", "c" ) ]


matches q e =
    List.any (fold >> String.contains (fold (String.trim q))) [ e.ie, e.fr, e.en, e.variants, e.id ]
