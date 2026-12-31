module Data exposing (..)

import Dict exposing (Dict)
import Json.Decode as D
import Json.Encode as E


type alias Fields =
    Dict String String


num =
    String.fromInt


int s =
    String.toInt s |> Maybe.withDefault 0


get k fields =
    Dict.get k fields |> Maybe.withDefault ""


fallback d s =
    if s == "" then
        d

    else
        s


set pairs fields =
    List.foldl (\( k, v ) -> Dict.insert k v) fields pairs


pack fields =
    E.encode 0 (E.dict identity E.string fields)


unpack raw =
    D.decodeString (D.dict D.string) raw |> Result.withDefault Dict.empty


packList xs =
    E.encode 0 (E.list E.string xs)


unpackList raw =
    D.decodeString (D.list D.string) raw |> Result.withDefault []


at i xs =
    List.drop i xs |> List.head |> Maybe.withDefault ""


without i xs =
    List.take i xs ++ List.drop (i + 1) xs


replaceAt i v xs =
    List.take i xs ++ [ v ] ++ List.drop (i + 1) xs


flag b =
    if b then
        "1"

    else
        "0"
