module Lexicon exposing (Entry, decoder)

import Json.Decode as Decode exposing (Decoder)


type alias Entry =
    { id : String
    , preferred : String
    , french : String
    , english : String
    }


decoder : Decoder Entry
decoder =
    Decode.map4 Entry
        (Decode.field "id" Decode.string)
        (Decode.field "preferred" Decode.string)
        (Decode.at [ "equivalents", "fr" ] (Decode.index 0 Decode.string))
        (Decode.at [ "equivalents", "en" ] (Decode.index 0 Decode.string))
