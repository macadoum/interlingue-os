module Main exposing (main)

import Browser
import Html exposing (Html, button, code, div, h1, h2, main_, p, span, text)
import Html.Attributes exposing (attribute, lang)
import Html.Events exposing (onClick)
import Json.Decode as Decode
import Lexicon exposing (Entry)


type alias Catalog =
    { slogan : String
    , instruction : String
    , notice : String
    , initialConcept : String
    , error : String
    }


type alias Flags =
    { entries : Decode.Value, catalog : Catalog }


type Model
    = Loaded Catalog (List Entry) Entry
    | Failed String


type Msg
    = Select Entry


main : Program Flags Model Msg
main =
    Browser.element
        { init = init
        , update = update
        , subscriptions = always Sub.none
        , view = view
        }


init : Flags -> ( Model, Cmd Msg )
init { entries, catalog } =
    let
        model =
            case Decode.decodeValue (Decode.list Lexicon.decoder) entries of
                Ok terms ->
                    case List.filter (\term -> term.id == catalog.initialConcept) terms |> List.head of
                        Just selected ->
                            Loaded catalog terms selected

                        Nothing ->
                            Failed catalog.error

                Err _ ->
                    Failed catalog.error
    in
    ( model, Cmd.none )


update : Msg -> Model -> ( Model, Cmd Msg )
update (Select selected) model =
    case model of
        Loaded catalog terms _ ->
            ( Loaded catalog terms selected, Cmd.none )

        Failed _ ->
            ( model, Cmd.none )


view : Model -> Html Msg
view model =
    case model of
        Failed message ->
            main_ [ attribute "role" "alert" ] [ text message ]

        Loaded catalog terms selected ->
            main_ []
                [ h1 [] [ text "Interlingue OS" ]
                , p [] [ text catalog.slogan ]
                , h2 [] [ text catalog.notice ]
                , p [] [ text catalog.instruction ]
                , div [] (List.map (termButton selected.id) terms)
                , div [ attribute "aria-live" "polite" ]
                    [ code [] [ text selected.id ]
                    , p []
                        [ span [ lang "fr" ] [ text ("FR · " ++ selected.french) ]
                        , span [ lang "en" ] [ text ("EN · " ++ selected.english) ]
                        ]
                    ]
                ]


termButton : String -> Entry -> Html Msg
termButton selectedId term =
    button
        [ onClick (Select term)
        , attribute "aria-pressed"
            (if term.id == selectedId then
                "true"

             else
                "false"
            )
        ]
        [ text term.preferred ]
