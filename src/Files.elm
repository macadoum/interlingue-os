module Files exposing (..)

import Json.Decode as D
import Json.Encode as E


type alias File =
    { id : Int, parent : Int, name : String, body : Maybe String }


decoder =
    D.map4 File (D.field "id" D.int) (D.field "parent" D.int) (D.field "name" D.string) (D.field "body" (D.nullable D.string))


encode f =
    E.object [ ( "id", E.int f.id ), ( "parent", E.int f.parent ), ( "name", E.string f.name ), ( "body", Maybe.withDefault E.null (Maybe.map E.string f.body) ) ]


get id fs =
    List.filter (\f -> f.id == id) fs |> List.head


children p fs =
    List.filter (\f -> f.parent == p) fs
        |> List.sortBy
            (\f ->
                ( if f.body == Nothing then
                    0

                  else
                    1
                , String.toLower f.name
                )
            )


next fs =
    1 + Maybe.withDefault 0 (List.maximum (List.map .id fs))


inside ancestor id fs =
    if ancestor == id then
        True

    else
        case get id fs of
            Nothing ->
                False

            Just f ->
                inside ancestor f.parent fs


path root id fs =
    case get id fs of
        Nothing ->
            root

        Just f ->
            path root f.parent fs ++ " / " ++ f.name


named p name fs =
    children p fs |> List.filter (\f -> String.toLower f.name == String.toLower name) |> List.head


valid name =
    name /= "" && name /= "." && name /= ".." && not (String.any (\c -> List.member c [ '/', '\\' ]) name)


put f fs =
    f :: List.filter (\a -> a.id /= f.id) fs


clone original parent source name fs =
    let
        id =
            next fs

        add child acc =
            clone original id child child.name acc
    in
    List.foldl add ({ source | id = id, parent = parent, name = name } :: fs) (children source.id original)


unique p base fs n =
    let
        name =
            base ++ " (" ++ String.fromInt n ++ ")"
    in
    if named p name fs == Nothing then
        name

    else
        unique p base fs (n + 1)
