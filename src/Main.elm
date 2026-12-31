port module Main exposing (main)

import Browser
import Browser.Events as Events
import Calc
import Dict exposing (Dict)
import Files as F exposing (File)
import Html exposing (..)
import Html.Attributes as A
import Html.Events as H
import Html.Keyed as Keyed
import Json.Decode as D
import Json.Encode as E
import Lexicon exposing (Entry)
import Task
import Time


port store : E.Value -> Cmd msg


port failed : (() -> msg) -> Sub msg


type App
    = Files
    | Notes
    | Calc
    | Display
    | Lex


apps =
    [ Files, Notes, Calc, Display, Lex ]


key a =
    case a of
        Files ->
            "files"

        Notes ->
            "notes"

        Calc ->
            "calc"

        Display ->
            "display"

        Lex ->
            "lex"


type alias Win =
    { app : App, x : Int, y : Int, w : Int, h : Int, hidden : Bool, full : Bool }


type alias Pref =
    { paper : String, color : String, light : Int }


defaults =
    Pref "hills" "blue" 100


type alias Profile =
    { files : List File, pref : Pref, help : Bool, proposals : Dict String String }


profileDecoder =
    D.map4 Profile
        (D.field "files" (D.list F.decoder))
        (D.field "pref" (D.map3 Pref (D.field "paper" D.string) (D.field "color" D.string) (D.field "light" D.int)))
        (D.field "help" D.bool)
        (D.field "proposals" (D.dict D.string))


encode p =
    E.object [ ( "files", E.list F.encode p.files ), ( "help", E.bool p.help ), ( "proposals", E.dict identity E.string p.proposals ), ( "pref", E.object [ ( "paper", E.string p.pref.paper ), ( "color", E.string p.pref.color ), ( "light", E.int p.pref.light ) ] ) ]


type Menu
    = Start
    | Context Int Int (Maybe Int)


type Dialog
    = Ask String Msg
    | Info File
    | Create
    | Rename File
    | SaveAs
    | Pick
    | About


type alias Model =
    { ui : Dict String String, terms : List Entry, slogan : String, profile : Profile, progress : (), w : Int, h : Int, wins : List Win, drag : Maybe ( Win, ( Int, Int ), Bool ), menu : Maybe Menu, dialog : Maybe Dialog, input : String, target : Int, warning : String, toast : String, ttl : Int, clock : String, zone : Time.Zone, folder : Int, selected : Int, clip : Maybe ( Bool, Int ), doc : Maybe Int, body : String, dirty : Bool, calc : Calc.Model, draft : Pref, query : String, term : String, proposal : String, blocked : Bool }


type alias Flags =
    { ui : List (List String), terms : List Entry, slogan : String, profile : D.Value, w : Int, h : Int }


init : Flags -> ( Model, Cmd Msg )
init flags =
    let
        ui =
            Dict.fromList
                (List.filterMap
                    (\row ->
                        case row of
                            [ k, v ] ->
                                Just ( k, v )

                            _ ->
                                Nothing
                    )
                    flags.ui
                    ++ List.map (\e -> ( Lexicon.key e, e.ie )) flags.terms
                )

        label k =
            Maybe.withDefault k (Dict.get k ui)

        initial =
            Profile [ File 1 0 (label "docs") Nothing, File 2 0 (label "work") Nothing, File 3 1 (label "welcome") (Just (label "intro")) ] defaults True Dict.empty

        decoded =
            D.decodeValue (D.nullable profileDecoder) flags.profile

        p =
            Result.withDefault Nothing decoded |> Maybe.withDefault initial

        blocked =
            Result.toMaybe decoded == Nothing
    in
    ( { ui = ui
      , terms = flags.terms
      , slogan = flags.slogan
      , profile = p
      , progress = ()
      , w = flags.w
      , h = flags.h - 42
      , wins = []
      , drag = Nothing
      , menu = Nothing
      , dialog = Nothing
      , input = ""
      , target = 1
      , warning = ""
      , toast =
            if blocked then
                "fail"

            else
                ""
      , ttl = 0
      , clock = ""
      , zone = Time.utc
      , folder = 1
      , selected = 0
      , clip = Nothing
      , doc = Nothing
      , body = ""
      , dirty = False
      , calc = Calc.init
      , draft = p.pref
      , query = ""
      , term = "file.open"
      , proposal = Maybe.withDefault "" (Dict.get "file.open" p.proposals)
      , blocked = blocked
      }
    , Task.perform identity (Task.map2 Zone Time.here Time.now)
    )


type Msg
    = Launch App
    | Focus App
    | Close App
    | Hide App
    | Max App
    | Taskbar App
    | Drag Win Bool Int Int
    | Move Int Int
    | End
    | Resize Int Int
    | Tick Time.Posix
    | Zone Time.Zone Time.Posix
    | Background
    | StartMenu
    | Popup (Maybe Int) Int Int
    | Show Dialog
    | Cancel
    | Input String
    | Confirm
    | Target String
    | Select Int
    | Open Int
    | Delete File
    | Clip Bool Int
    | Paste
    | Edit String
    | New
    | Save
    | Write File
    | Load File
    | Key String
    | Draft Pref
    | Apply
    | Help
    | Query String
    | Choose String
    | Propose String
    | Submit
    | Error
    | Dismiss
    | Escape
    | Noop


t m k =
    Maybe.withDefault k (Dict.get k m.ui)


px n =
    String.fromInt n ++ "px"


fit m w =
    let
        width =
            min w.w m.w

        height =
            min w.h m.h
    in
    { w | x = clamp 0 (m.w - width) w.x, y = clamp 0 (m.h - height) w.y, w = width, h = height }


window m a =
    List.filter (\w -> w.app == a) m.wins |> List.head


front m =
    List.filter (not << .hidden) m.wins |> List.head |> Maybe.map .app


remove a m =
    { m | wins = List.filter (\w -> w.app /= a) m.wins }


raise w m =
    { m | wins = { w | hidden = False } :: (remove w.app m).wins, menu = Nothing }


launch a m =
    case window m a of
        Just w ->
            raise w m

        Nothing ->
            let
                ( width, height ) =
                    case a of
                        Calc ->
                            ( 302, 382 )

                        Lex ->
                            ( 685, 454 )

                        Display ->
                            ( 456, 464 )

                        Files ->
                            ( 670, 430 )

                        Notes ->
                            ( 566, 398 )

                n =
                    List.length m.wins

                x =
                    if a == Calc then
                        m.w - width - 56

                    else
                        (m.w - width) // 2 + 28 * n
            in
            raise (fit m (Win a x ((m.h - height) // 2 + 24 * n) width height False False)) m


notify k m =
    { m | toast = k, ttl = 4 }


ask d m =
    { m
        | dialog = Just d
        , menu = Nothing
        , input =
            case d of
                Rename f ->
                    f.name

                SaveAs ->
                    Maybe.withDefault (t m "untitled" ++ ".txt") (Maybe.map .name (m.doc |> Maybe.andThen (\id -> F.get id m.profile.files)))

                _ ->
                    ""
        , target =
            if d == SaveAs then
                Maybe.withDefault m.folder (m.doc |> Maybe.andThen (\id -> F.get id m.profile.files) |> Maybe.map .parent)

            else
                m.folder
        , warning = ""
    }


guard action m =
    if m.dirty then
        ask (Ask "discard" action) m

    else
        change action m


setFiles fs m =
    let
        p =
            m.profile
    in
    { m | profile = { p | files = fs }, dialog = Nothing, menu = Nothing }


change : Msg -> Model -> Model
change msg m =
    let
        p =
            m.profile

        fs =
            p.files

        name =
            String.trim m.input

        modify a fn =
            case window m a of
                Nothing ->
                    m

                Just w ->
                    raise (fn w) m

        finish f =
            notify "changed" (setFiles (F.put f fs) { m | selected = f.id })

        bad =
            { m | warning = "invalid" }

        pick e =
            { m | term = e, proposal = Maybe.withDefault "" (Dict.get e p.proposals) }

        closed =
            { m | dialog = Nothing, warning = "" }
    in
    case msg of
        Launch a ->
            launch a m

        Focus a ->
            modify a identity

        Close Notes ->
            if m.dirty then
                ask (Ask "discard" (Close Notes)) m

            else
                remove Notes { m | doc = Nothing, body = "" }

        Close Display ->
            remove Display { m | draft = p.pref }

        Close a ->
            remove a m

        Hide a ->
            { m
                | wins =
                    List.map
                        (\w ->
                            if w.app == a then
                                { w | hidden = True }

                            else
                                w
                        )
                        m.wins
                , menu = Nothing
            }

        Max a ->
            modify a (\w -> { w | full = not w.full })

        Taskbar a ->
            if front m == Just a then
                change (Hide a) m

            else
                launch a m

        Drag w sizing x y ->
            raise w
                { m
                    | drag =
                        if w.full then
                            Nothing

                        else
                            Just ( w, ( x, y ), sizing )
                }

        Move x y ->
            case m.drag of
                Nothing ->
                    m

                Just ( w, ( sx, sy ), sizing ) ->
                    raise
                        (fit m
                            (if sizing then
                                { w | w = clamp 290 (m.w - w.x) (w.w + x - sx), h = clamp 205 (m.h - w.y) (w.h + y - sy) }

                             else
                                { w | x = w.x + x - sx, y = w.y + y - sy }
                            )
                        )
                        m

        End ->
            { m | drag = Nothing }

        Resize w h ->
            let
                resized =
                    { m | w = w, h = h - 42 }
            in
            { resized | wins = List.map (fit resized) m.wins }

        Zone z now ->
            change (Tick now) { m | zone = z }

        Tick now ->
            let
                pad n =
                    String.padLeft 2 '0' (String.fromInt n)
            in
            { m
                | clock = pad (Time.toHour m.zone now) ++ ":" ++ pad (Time.toMinute m.zone now)
                , ttl = max 0 (m.ttl - 1)
                , toast =
                    if m.ttl == 1 then
                        ""

                    else
                        m.toast
            }

        Background ->
            { m | menu = Nothing }

        StartMenu ->
            { m
                | menu =
                    if m.menu == Just Start then
                        Nothing

                    else
                        Just Start
            }

        Popup id x y ->
            { m | menu = Just (Context x y id), selected = Maybe.withDefault m.selected id }

        Show d ->
            ask d m

        Cancel ->
            closed

        Escape ->
            { closed | menu = Nothing, drag = Nothing }

        Input s ->
            { m | input = s, warning = "" }

        Target s ->
            { m | target = Maybe.withDefault 0 (String.toInt s), warning = "" }

        Select id ->
            { m | selected = id }

        Open id ->
            case F.get id fs of
                Just f ->
                    case f.body of
                        Just _ ->
                            if m.doc == Just id then
                                launch Notes closed

                            else
                                guard (Load f) closed

                        Nothing ->
                            { m | folder = id, selected = 0, menu = Nothing }

                Nothing ->
                    { m | folder = 0, selected = 0, menu = Nothing }

        Load f ->
            launch Notes { closed | doc = Just f.id, body = Maybe.withDefault "" f.body, dirty = False }

        Confirm ->
            case m.dialog of
                Just Create ->
                    if F.valid name && F.named m.folder name fs == Nothing then
                        finish (File (F.next fs) m.folder name Nothing)

                    else
                        bad

                Just (Rename f) ->
                    if F.valid name && Maybe.withDefault f.id (Maybe.map .id (F.named f.parent name fs)) == f.id then
                        finish { f | name = name }

                    else
                        bad

                Just SaveAs ->
                    if not (F.valid name) then
                        bad

                    else
                        case F.named m.target name fs of
                            Nothing ->
                                change (Write (File (F.next fs) m.target name (Just m.body))) closed

                            Just f ->
                                if f.body == Nothing then
                                    bad

                                else if Just f.id == m.doc then
                                    change (Write f) closed

                                else
                                    ask (Ask "replace" (Write f)) m

                Just (Ask prompt action) ->
                    change action
                        { closed
                            | dirty =
                                if prompt == "discard" then
                                    False

                                else
                                    m.dirty
                        }

                _ ->
                    closed

        Delete f ->
            let
                deleted id =
                    F.inside f.id id fs

                lost =
                    Maybe.withDefault False (Maybe.map deleted m.doc)
            in
            notify "changed"
                (setFiles (List.filter (not << deleted << .id) fs)
                    { m
                        | selected = 0
                        , clip =
                            m.clip
                                |> Maybe.andThen
                                    (\( cut, id ) ->
                                        if deleted id then
                                            Nothing

                                        else
                                            Just ( cut, id )
                                    )
                        , doc =
                            if lost then
                                Nothing

                            else
                                m.doc
                        , dirty = m.dirty || lost
                    }
                )

        Clip cut id ->
            notify
                (if cut then
                    "edit.cut"

                 else
                    "edit.copy"
                )
                { m | clip = Just ( cut, id ), menu = Nothing }

        Paste ->
            case m.clip |> Maybe.andThen (\( cut, id ) -> Maybe.map (Tuple.pair cut) (F.get id fs)) of
                Nothing ->
                    notify "bad" m

                Just ( cut, f ) ->
                    let
                        dest =
                            m.folder

                        conflict =
                            F.named dest f.name fs /= Nothing

                        newName =
                            if conflict then
                                F.unique dest f.name fs 2

                            else
                                f.name
                    in
                    if F.inside f.id dest fs || (cut && conflict) then
                        notify "bad" { m | menu = Nothing }

                    else if cut then
                        finish { f | parent = dest } |> (\r -> { r | clip = Nothing })

                    else
                        notify "changed" (setFiles (F.clone fs dest f newName fs) { m | selected = F.next fs })

        Edit s ->
            { m | body = s, dirty = True }

        New ->
            if m.dirty then
                ask (Ask "discard" New) m

            else
                launch Notes { m | doc = Nothing, body = "" }

        Save ->
            case m.doc |> Maybe.andThen (\id -> F.get id fs) of
                Nothing ->
                    ask SaveAs m

                Just f ->
                    change (Write f) m

        Write f ->
            notify "saved" (setFiles (F.put { f | body = Just m.body } fs) { m | doc = Just f.id, dirty = False, folder = f.parent, selected = f.id })

        Key k ->
            { m | calc = Calc.press (t m "error") k m.calc }

        Draft pref ->
            { m | draft = pref }

        Apply ->
            notify "done" { m | profile = { p | pref = m.draft } }

        Help ->
            { m | profile = { p | help = not p.help }, menu = Nothing }

        Query s ->
            let
                r =
                    pick (List.head (List.filter (Lexicon.matches s) m.terms) |> Maybe.map .id |> Maybe.withDefault "")
            in
            { r | query = s }

        Choose id ->
            pick id

        Propose s ->
            { m | proposal = s }

        Submit ->
            notify "saved" { m | profile = { p | proposals = Dict.insert m.term (String.trim m.proposal) p.proposals } }

        Error ->
            notify "fail" m

        Dismiss ->
            { m | toast = "" }

        Noop ->
            m


update msg m =
    let
        n =
            change msg m
    in
    if m.profile == n.profile then
        ( n, Cmd.none )

    else if m.blocked then
        ( notify "fail" n, Cmd.none )

    else
        ( n, store (encode n.profile) )


point fn =
    D.map2 fn (D.field "clientX" D.int) (D.field "clientY" D.int)


subscriptions m =
    Sub.batch
        [ failed (always Error)
        , Time.every 1000 Tick
        , Events.onResize Resize
        , Events.onKeyDown
            (D.map
                (\k ->
                    if k == "Escape" then
                        Escape

                    else
                        Noop
                )
                (D.field "key" D.string)
            )
        , if m.drag == Nothing then
            Sub.none

          else
            Sub.batch
                [ Events.onMouseMove
                    (D.field "buttons" D.int
                        |> D.andThen
                            (\buttons ->
                                if buttons == 0 then
                                    D.succeed End

                                else
                                    point Move
                            )
                    )
                , Events.onMouseUp (D.succeed End)
                ]
        ]


main =
    Browser.element { init = init, view = view, update = update, subscriptions = subscriptions }


box cls =
    div [ A.class cls ]


icon k =
    img [ A.src (k ++ ".svg"), A.alt "", A.draggable "false" ] []


hint m k =
    if m.profile.help then
        case List.filter (\e -> Lexicon.key e == k) m.terms |> List.head of
            Just e ->
                t m k ++ " · " ++ t m "provisional" ++ "\nFR · " ++ e.fr ++ "\nEN · " ++ e.en

            Nothing ->
                t m k

    else
        t m k


btn m k action attrs content =
    button ([ A.title (hint m k), A.attribute "aria-label" (t m k), H.onClick action ] ++ attrs) content


cmd m k action =
    btn m k action [] [ text (t m k) ]


stop event decoder =
    H.stopPropagationOn event (D.map (\v -> ( v, True )) decoder)


popup id =
    H.custom "contextmenu" (D.map (\msg -> { message = msg, stopPropagation = True, preventDefault = True }) (point (Popup id)))


pos x y =
    [ A.style "left" (px x), A.style "top" (px y) ]


blank =
    text ""


view m =
    let
        pref =
            m.profile.pref

        inert =
            A.property "inert" (E.bool (m.dialog /= Nothing))

        shortcut a =
            btn m (key a) (Launch a) [] [ icon (key a), span [] [ text (t m (key a)) ] ]

        task a =
            btn m (key a) (Taskbar a) [ A.classList [ ( "current", front m == Just a ) ] ] [ icon (key a), span [] [ text (t m (key a)) ] ]

        visible a =
            case window m a of
                Nothing ->
                    Nothing

                Just w ->
                    Just ( key a, frame m w )
    in
    div [ A.class ("desktop " ++ pref.color ++ " " ++ pref.paper), A.style "filter" ("brightness(" ++ String.fromInt pref.light ++ "%)"), H.on "mousedown" (D.succeed Background), popup Nothing ]
        [ box "brand" [ icon "logo", div [] [ text "Interlingue", em [] [ text "OS" ] ] ]
        , div [ A.class "shortcuts", inert ] (List.map shortcut apps)
        , Keyed.node "div" [ inert ] (List.filterMap visible apps)
        , div [ A.class "bar", inert ]
            [ btn m "start" StartMenu [ A.class "start", stop "mousedown" (D.succeed Noop) ] [ icon "logo", text (t m "start") ]
            , box "tasks" (List.map task (List.filter (\a -> window m a /= Nothing) apps))
            , box "tray"
                [ btn m
                    "help"
                    Help
                    [ A.classList [ ( "enabled", m.profile.help ) ]
                    , A.attribute "aria-pressed"
                        (if m.profile.help then
                            "true"

                         else
                            "false"
                        )
                    ]
                    [ text "?" ]
                , text "IE"
                , strong [] [ text m.clock ]
                ]
            ]
        , case m.menu of
            Just Start ->
                div [ A.class "startmenu", stop "mousedown" (D.succeed Noop) ] [ box "banner" [ icon "logo", text "Interlingue OS" ], box "programs" (List.map shortcut apps), box "base" [ cmd m "about" (Show About), helpButton m ] ]

            Just (Context x y id) ->
                div ([ A.class "context", stop "mousedown" (D.succeed Noop) ] ++ pos (max 0 (min (m.w - 208) x)) (max 0 (min (m.h - 310) y)))
                    (case id of
                        Nothing ->
                            [ cmd m "files" (Launch Files), cmd m "notes" (Launch Notes), cmd m "display" (Launch Display), helpButton m, cmd m "about" (Show About) ]

                        Just i ->
                            actions m (F.get i m.profile.files)
                    )

            Nothing ->
                blank
        , if m.toast == "" then
            blank

          else
            button [ A.class "toast", H.onClick Dismiss ] [ text (t m m.toast ++ "   ×") ]
        , case m.dialog of
            Just d ->
                dialogView m d

            Nothing ->
                blank
        ]


helpButton m =
    btn m
        "help"
        Help
        []
        [ text
            ((if m.profile.help then
                "✓ "

              else
                ""
             )
                ++ t m "help"
            )
        ]


frame m w =
    let
        a =
            w.app

        k =
            key a

        order =
            List.length m.wins - List.length (before a m.wins)

        rect =
            if w.full then
                { w | x = 0, y = 0, w = m.w, h = m.h }

            else
                w

        control label msg glyph =
            btn m label msg [ A.class label, stop "mousedown" (D.succeed Noop), stop "dblclick" (D.succeed Noop) ] [ text glyph ]

        title =
            if a == Notes then
                (if m.dirty then
                    "* "

                 else
                    ""
                )
                    ++ (m.doc |> Maybe.andThen (\id -> F.get id m.profile.files) |> Maybe.map .name |> Maybe.withDefault (t m "untitled"))
                    ++ " — "
                    ++ t m k

            else
                t m k
    in
    div ([ A.classList [ ( "window", True ), ( k, True ), ( "inactive", front m /= Just a ) ], A.style "z-index" (String.fromInt order), A.style "width" (px rect.w), A.style "height" (px rect.h), A.hidden w.hidden, stop "mousedown" (D.succeed (Focus a)), stop "contextmenu" (D.succeed Noop) ] ++ pos rect.x rect.y)
        [ div [ A.class "title", stop "mousedown" (point (Drag w False)), H.onDoubleClick (Max a) ]
            [ icon k
            , span [] [ text title ]
            , control "mini" (Hide a) "−"
            , control
                (if w.full then
                    "restore"

                 else
                    "max"
                )
                (Max a)
                (if w.full then
                    "❐"

                 else
                    "□"
                )
            , control "file.close" (Close a) "×"
            ]
        , box "content"
            [ case a of
                Files ->
                    explorer m

                Notes ->
                    editor m

                Calc ->
                    calculator m

                Display ->
                    display m

                Lex ->
                    dictionary m
            ]
        , if w.full then
            blank

          else
            div [ A.class "resize", stop "mousedown" (point (Drag w True)) ] []
        ]


before a wins =
    case wins of
        [] ->
            []

        w :: ws ->
            if w.app == a then
                []

            else
                w :: before a ws


actions m file =
    let
        item f =
            [ cmd m "file.open" (Open f.id), cmd m "file.rename" (Show (Rename f)), cmd m "edit.copy" (Clip False f.id), cmd m "edit.cut" (Clip True f.id), cmd m "file.delete" (Show (Ask "delete" (Delete f))), cmd m "props" (Show (Info f)) ]
    in
    [ cmd m "folder" (Show Create), btn m "edit.paste" Paste [ A.disabled (m.clip == Nothing) ] [ text (t m "edit.paste") ] ] ++ Maybe.withDefault [] (Maybe.map item file)


path m id =
    F.path (t m "system.computer") id m.profile.files


kind f =
    if f.body == Nothing then
        "file.folder"

    else
        "text"


count m f =
    case f.body of
        Just s ->
            String.fromInt (String.length s) ++ " " ++ t m "chars"

        Nothing ->
            String.fromInt (List.length (F.children f.id m.profile.files)) ++ " " ++ t m "items"


explorer m =
    let
        fs =
            m.profile.files

        children =
            F.children m.folder fs

        selected =
            F.get m.selected fs

        tree depth id label =
            button [ A.classList [ ( "chosen", id == m.folder ) ], A.style "padding-left" (px (6 + depth * 13)), H.onClick (Open id) ]
                [ icon
                    (if id == 0 then
                        "display"

                     else
                        "folder"
                    )
                , text label
                ]
                :: List.concatMap (\f -> tree (depth + 1) f.id f.name) (List.filter (\f -> f.body == Nothing) (F.children id fs))

        row f =
            button [ A.classList [ ( "chosen", m.selected == f.id ), ( "cut", m.clip == Just ( True, f.id ) ) ], H.onClick (Select f.id), H.onDoubleClick (Open f.id), popup (Just f.id), A.title (count m f) ]
                [ icon
                    (if f.body == Nothing then
                        "folder"

                     else
                        "notes"
                    )
                , span [] [ text f.name ]
                ]

        parent =
            Maybe.withDefault 0 (Maybe.map .parent (F.get m.folder fs))
    in
    box "layout"
        [ box "toolbar" (actions m selected)
        , box "address" [ btn m "up" (Open parent) [ A.disabled (m.folder == 0) ] [ text "⬆" ], span [] [ text (path m m.folder) ] ]
        , box "split"
            [ box "tree" (tree 0 0 (t m "system.computer"))
            , div [ A.class "listing", popup (Just 0) ]
                (if List.isEmpty children then
                    [ text (t m "empty") ]

                 else
                    List.map row children
                )
            ]
        , box "status" [ text (t m "items" ++ " · " ++ String.fromInt (List.length children) ++ Maybe.withDefault "" (Maybe.map (\f -> "     |     " ++ count m f) selected)) ]
        ]


editor m =
    box "layout"
        [ box "toolbar" [ cmd m "new" New, cmd m "file.open" (Show Pick), cmd m "file.save" Save, cmd m "file.save_as" (Show SaveAs) ]
        , textarea
            [ H.preventDefaultOn "keydown"
                (D.map3
                    (\ctrl shift k ->
                        if ctrl && String.toLower k == "s" then
                            ( if shift then
                                Show SaveAs

                              else
                                Save
                            , True
                            )

                        else
                            ( Noop, False )
                    )
                    (D.field "ctrlKey" D.bool)
                    (D.field "shiftKey" D.bool)
                    (D.field "key" D.string)
                )
            , A.value m.body
            , H.onInput Edit
            , A.spellcheck False
            , A.attribute "aria-label" (t m "text")
            ]
            []
        , box "status" [ text (t m "chars" ++ " · " ++ String.fromInt (String.length m.body)) ]
        ]


calculator m =
    let
        pad k =
            button [ H.onClick (Key k), A.classList [ ( "op", List.member k [ "÷", "×", "−", "+", "=" ] ) ] ] [ text k ]
    in
    box "calculator" [ box "screen" [ small [] [ text (Maybe.withDefault "" (Maybe.map (\( n, op ) -> String.fromFloat n ++ " " ++ op) m.calc.pending)) ], div [] [ text m.calc.screen ] ], box "pad" (List.map pad (String.words "C ⌫ ± ÷ 7 8 9 × 4 5 6 − 1 2 3 + 0 . =")) ]


display m =
    let
        d =
            m.draft

        choice label keys current updatePref =
            labelView m label [ select [ H.onInput (updatePref >> Draft) ] (List.map (\k -> option [ A.value k, A.selected (current == k) ] [ text (t m k) ]) keys) ]
    in
    box "settings" [ div [ A.class ("preview " ++ d.paper ++ " " ++ d.color), A.style "filter" ("brightness(" ++ String.fromInt d.light ++ "%)") ] [ box "sample" [ box "title" [ text (t m "ui.window") ] ] ], choice "paper" [ "hills", "sunset", "sea" ] d.paper (\v -> { d | paper = v }), choice "color" [ "blue", "green", "purple" ] d.color (\v -> { d | color = v }), labelView m "light" [ input [ A.type_ "range", A.min "45", A.max "125", A.value (String.fromInt d.light), H.onInput (\v -> Draft { d | light = Maybe.withDefault 100 (String.toInt v) }) ] [], text (String.fromInt d.light ++ "%") ], helpButton m, box "buttons" [ cmd m "settings.reset" (Draft defaults), cmd m "settings.apply" Apply ] ]


labelView m k nodes =
    label [ A.title (hint m k) ] (span [] [ text (t m k) ] :: nodes)


dictionary m =
    let
        results =
            List.filter (Lexicon.matches m.query) m.terms |> List.sortBy (.ie >> String.toLower)

        item e =
            button [ A.classList [ ( "chosen", m.term == e.id ) ], H.onClick (Choose e.id) ] [ text e.ie ]

        detail e =
            box "definition"
                [ h2 [] [ text e.ie ]
                , if e.status == "validated" then
                    blank

                  else
                    span [ A.class "badge" ] [ text (t m "provisional") ]
                , p [] [ text (t m "fr" ++ " · "), span [ A.lang "fr" ] [ text e.fr ] ]
                , p [] [ text (t m "en" ++ " · "), span [ A.lang "en" ] [ text e.en ] ]
                , labelView m "proposal" [ textarea [ A.value m.proposal, H.onInput Propose ] [] ]
                , box "buttons" [ small [] [ text (t m "local") ], btn m "file.save" Submit [ A.disabled (String.trim m.proposal == "") ] [ text (t m "file.save") ] ]
                ]
    in
    box "layout"
        [ box "address" [ strong [] [ text (t m "browser.search") ], input [ A.type_ "search", A.placeholder (t m "search"), A.value m.query, H.onInput Query ] [], text (String.fromInt (List.length results)) ]
        , box "split"
            [ box "terms" (List.map item results)
            , case List.filter (\e -> e.id == m.term) results |> List.head of
                Just e ->
                    detail e

                Nothing ->
                    p [] [ text (t m "none") ]
            ]
        ]


dialogView m d =
    let
        fs =
            m.profile.files

        named title fields =
            ( t m title, fields ++ [ labelView m "name" [ input [ A.value m.input, H.onInput Input, A.autofocus True ] [] ] ], True )

        optionFor id =
            option [ A.value (String.fromInt id), A.selected (id == m.target) ] [ text (path m id) ]

        docs =
            List.filter (\f -> f.body /= Nothing) fs

        ( caption, contents, confirm ) =
            case d of
                Create ->
                    named "folder" []

                Rename _ ->
                    named "file.rename" []

                SaveAs ->
                    named "file.save_as" [ labelView m "place" [ select [ H.onInput Target ] (List.map optionFor (0 :: List.map .id (List.filter (\f -> f.body == Nothing) fs))) ] ]

                Pick ->
                    ( t m "file.open"
                    , [ box "picker"
                            (if List.isEmpty docs then
                                [ text (t m "none") ]

                             else
                                List.map (\f -> button [ A.type_ "button", H.onClick (Open f.id) ] [ icon "notes", text (path m f.id) ]) docs
                            )
                      ]
                    , False
                    )

                Info f ->
                    ( t m "props", [ h3 [] [ text f.name ], p [] [ text (t m (kind f)) ], p [] [ text (path m f.parent) ], p [] [ text (count m f) ] ], False )

                Ask k _ ->
                    ( t m "system.computer", [ p [] [ text (t m k) ] ], True )

                About ->
                    ( t m "about", [ h3 [] [ text m.slogan ], p [] [ text (t m "provisional" ++ " · ie") ], a [ A.href "https://github.com/macadoum/interlingue-os", A.target "_blank" ] [ text "Interlingue OS · CC BY-SA 4.0" ], text " · ", a [ A.href "LICENSE.txt", A.target "_blank" ] [ text "MIT" ], text " · ", a [ A.href "THIRD-PARTY.txt", A.target "_blank" ] [ text "Elm" ] ], False )
    in
    div [ A.class "shade", stop "contextmenu" (D.succeed Noop) ]
        [ Html.form [ A.class "dialog", A.attribute "role" "dialog", H.onSubmit Confirm ]
            [ box "title" [ text caption ]
            , box "fields"
                (contents
                    ++ [ strong [] [ text (t m m.warning) ]
                       , box "buttons"
                            [ if confirm then
                                btn m "dialog.cancel" Cancel [ A.type_ "button" ] [ text (t m "dialog.cancel") ]

                              else
                                blank
                            , button [ A.type_ "submit" ] [ text (t m "ok") ]
                            ]
                       ]
                )
            ]
        ]
