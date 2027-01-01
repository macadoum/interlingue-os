port module Main exposing (main)

import Browser
import Browser.Dom
import Browser.Events as Events
import Calc
import Chess
import Console
import Data exposing (Fields, at, fallback, flag, get, int, num, pack, packList, replaceAt, set, unpack, unpackList, without)
import Dict exposing (Dict)
import Files as F exposing (File)
import Free
import Html exposing (..)
import Html.Attributes as A
import Html.Events as H
import Html.Keyed as Keyed
import Json.Decode as D
import Json.Encode as E
import Learn
import Lexicon exposing (Entry)
import Mines
import Set
import Sheet
import Sites
import Snake
import Study
import Task
import Time
import Writer


port transfer : ( String, E.Value ) -> Cmd msg


port imported : (D.Value -> msg) -> Sub msg


port inspect : (String -> msg) -> Sub msg


port feedback : (String -> msg) -> Sub msg


port sound : ( String, Int, Int ) -> Cmd msg


port store : E.Value -> Cmd msg


port blurGame : (() -> msg) -> Sub msg


port failed : (() -> msg) -> Sub msg


type App
    = Files
    | Notes
    | Calc
    | Display
    | Lex
    | Extra String


gameKeys =
    String.words "chess freecell mines snake"


apps =
    [ Files, Notes, Calc, Display, Lex ] ++ List.map Extra (String.words "academy lab panel web writer sheet mail forum chat calendar media paint reader terminal bin") ++ List.map Extra gameKeys


key a =
    case a of
        Extra k ->
            k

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
    { files : List File, pref : Pref, help : Bool, proposals : Dict String String, data : Fields }


profileDecoder =
    D.map5 Profile
        (D.field "files" (D.list F.decoder))
        (D.field "pref" (D.map3 Pref (D.field "paper" D.string) (D.field "color" D.string) (D.field "light" D.int)))
        (D.field "help" D.bool)
        (D.field "proposals" (D.dict D.string))
        (D.keyValuePairs D.value
            |> D.andThen
                (\pairs ->
                    if List.any (Tuple.first >> (==) "data") pairs then
                        D.field "data" (D.dict D.string)

                    else
                        D.succeed Dict.empty
                )
        )


encode p =
    let
        -- A session-only history must also disappear on reload or profile export.
        data =
            if get "clearOnExit" p.data == "1" then
                Dict.insert "history" "[]" p.data

            else
                p.data
    in
    E.object [ ( "data", E.dict identity E.string data ), ( "files", E.list F.encode p.files ), ( "help", E.bool p.help ), ( "proposals", E.dict identity E.string p.proposals ), ( "pref", E.object [ ( "paper", E.string p.pref.paper ), ( "color", E.string p.pref.color ), ( "light", E.int p.pref.light ) ] ) ]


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
    | Instructions String
    | SaveFor String
    | PickFor String


type alias Model =
    { ui : Dict String String
    , terms : List Entry
    , slogan : String
    , profile : Profile
    , events : List Event
    , portal : Bool
    , day : Int
    , mines : Mines.Model
    , snake : Snake.Model
    , chess : Chess.Model
    , cards : Free.Model
    , tmp : Fields
    , now : Time.Posix
    , viewport : ( Int, Int )
    , held : String
    , mouse : ( Int, Int )
    , lastClick : Int
    , w : Int
    , h : Int
    , wins : List Win
    , drag : Maybe ( Win, ( Int, Int ), Bool )
    , menu : Maybe Menu
    , dialog : Maybe Dialog
    , input : String
    , target : Int
    , warning : String
    , toast : String
    , ttl : Int
    , clock : String
    , zone : Time.Zone
    , folder : Int
    , selected : Int
    , clip : Maybe ( Bool, Int )
    , doc : Maybe Int
    , body : String
    , dirty : Bool
    , calc : Calc.Model
    , draft : Pref
    , query : String
    , term : String
    , proposal : String
    , blocked : Bool
    }


type alias Flags =
    { portal : Bool, day : Int, ui : List (List String), terms : List Entry, slogan : String, profile : D.Value, seed : Int, w : Int, h : Int }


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
            Profile [ File 1 0 (label "docs") Nothing, File 2 0 (label "work") Nothing, File 3 1 (label "welcome") (Just (label "intro")) ] defaults True Dict.empty Dict.empty

        decoded =
            D.decodeValue
                (D.nullable
                    (profileDecoder
                        |> D.andThen
                            (\candidate ->
                                if validProfile candidate then
                                    D.succeed candidate

                                else
                                    D.fail "profile"
                            )
                    )
                )
                flags.profile

        p =
            Result.withDefault Nothing decoded |> Maybe.withDefault initial

        blocked =
            Result.toMaybe decoded == Nothing
    in
    ( virtualSize
        { ui = ui
        , terms = List.sortBy (.ie >> Lexicon.fold) flags.terms
        , slogan = flags.slogan
        , profile = p
        , events = []
        , portal = flags.portal
        , day = flags.day
        , mines = Mines.init flags.seed "beginner"
        , snake = Snake.init flags.seed
        , chess = Chess.restore (get "chess.board" p.data)
        , cards = Free.restore flags.seed (get "free.board" p.data)
        , tmp = Dict.empty
        , now = Time.millisToPosix 0
        , viewport = ( flags.w, flags.h )
        , held = ""
        , mouse = ( 0, 0 )
        , lastClick = 0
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
        , folder =
            if Maybe.map .body (F.get 1 p.files) /= Just Nothing then
                0

            else
                1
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
    | Uncover Int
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
    | Transfer String E.Value
    | Import D.Value
    | Submit
    | Error
    | Dismiss
    | Escape
    | Noop
    | Run (Model -> Model)
    | Tone String
    | FocusTerm String
    | FocusCell String
    | Repeat
    | Hold String
    | MouseTest Bool
    | ClickTime Bool Time.Posix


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
    if not (installed m a) then
        notify "missing" { m | menu = Nothing }

    else
        case window m a of
            Just w ->
                raise w m

            Nothing ->
                let
                    ( width, height ) =
                        case a of
                            Extra k ->
                                case k of
                                    "writer" ->
                                        ( 904, 674 )

                                    "academy" ->
                                        ( 820, 628 )

                                    "chess" ->
                                        ( 908, 650 )

                                    "paint" ->
                                        ( 962, 656 )

                                    "freecell" ->
                                        ( 1000, 675 )

                                    "sheet" ->
                                        ( 980, 658 )

                                    "web" ->
                                        ( 1004, 680 )

                                    "terminal" ->
                                        ( 820, 532 )

                                    "mines" ->
                                        ( 812, 594 )

                                    "snake" ->
                                        ( 648, 572 )

                                    _ ->
                                        ( 790, 552 )

                            Calc ->
                                ( 302, 382 )

                            Lex ->
                                ( 840, 596 )

                            Display ->
                                ( 456, 464 )

                            Files ->
                                ( 670, 430 )

                            Notes ->
                                ( 566, 398 )

                    n =
                        modBy 7 (List.length m.wins)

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
                SaveFor k ->
                    docName k m

                Rename f ->
                    f.name

                SaveAs ->
                    Maybe.withDefault (t m "untitled" ++ ".txt") (Maybe.map .name (m.doc |> Maybe.andThen (\id -> F.get id m.profile.files)))

                _ ->
                    ""
        , target =
            case d of
                SaveFor k ->
                    Maybe.withDefault m.folder (Maybe.map .parent (F.get (docId k m) m.profile.files))

                SaveAs ->
                    Maybe.withDefault m.folder (m.doc |> Maybe.andThen (\id -> F.get id m.profile.files) |> Maybe.map .parent)

                _ ->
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
        FocusCell ref ->
            put [ ( "active", ref ) ] m

        Run fn ->
            fn m

        Tone _ ->
            m

        Hold s ->
            typeKey s { m | held = s }

        Repeat ->
            typeKey m.held m

        MouseTest _ ->
            m

        ClickTime primary now ->
            testClick primary now m

        Launch a ->
            launch a m |> whenStep (a == Extra "bin" && setting "trashed" m /= "") "bin"

        Focus a ->
            modify a identity

        Close (Extra k) ->
            closeExtra k m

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
                    virtualSize { m | viewport = ( w, h ) }
            in
            { resized | wins = List.map (fit resized) m.wins }

        Zone z now ->
            change (Tick now) { m | zone = z }

        Uncover _ ->
            m

        Tick actual ->
            let
                now =
                    virtualTime m actual

                pad n =
                    String.padLeft 2 '0' (String.fromInt n)
            in
            tickExtras actual
                { m
                    | day = Time.posixToMillis actual // 86400000
                    , mines = Mines.update (Mines.Clock (Time.posixToMillis actual)) m.mines
                    , now = now
                    , clock = pad (Time.toHour m.zone now) ++ ":" ++ pad (Time.toMinute m.zone now)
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
            put [ ( "inspect", "" ) ] { closed | menu = Nothing, drag = Nothing }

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
                            if kind f /= "text" then
                                openFor (kind f) f closed

                            else if m.doc == Just id then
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
                Just (SaveFor k) ->
                    saveNamed k name m

                Just Create ->
                    if F.valid name && F.named m.folder name fs == Nothing then
                        record Created (finish (File (F.next fs) m.folder name Nothing)) |> step "folder"

                    else
                        bad

                Just (Rename f) ->
                    if F.valid name && Maybe.withDefault f.id (Maybe.map .id (F.named f.parent name fs)) == f.id then
                        finish { f | name = name } |> whenStep (f.body /= Nothing && f.name /= name) "rename"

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
                                if kind f /= "text" then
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
            recycle f m <|
                notify "removed"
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
                        finish { f | parent = dest } |> (\r -> { r | clip = Nothing }) |> whenStep (f.body /= Nothing) "move"

                    else
                        notify "changed" (setFiles (F.clone fs dest f newName fs) { m | selected = F.next fs }) |> whenStep (f.body /= Nothing) "copy"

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
            record Saved <|
                (if F.get f.id fs == Nothing then
                    record Created

                 else
                    identity
                )
                <|
                    notify "saved" (setFiles (F.put { f | body = Just m.body } fs) { m | doc = Just f.id, dirty = False, folder = f.parent, selected = f.id })

        Key k ->
            { m | calc = Calc.press (t m "error") k m.calc }

        Draft pref ->
            { m | draft = pref }

        Apply ->
            notify "done" { m | profile = { p | pref = m.draft } }
                |> whenStep (p.pref.paper /= m.draft.paper) "paper"
                |> whenStep (p.pref.color /= m.draft.color) "color"
                |> whenStep (p.pref.light /= m.draft.light) "light"
                |> record Configured

        Help ->
            assistance
                (if p.help then
                    "aid2"

                 else
                    "aid1"
                )
                { m | menu = Nothing }

        Query s ->
            let
                r =
                    pick (List.head (resultsFor s m) |> Maybe.map .id |> Maybe.withDefault "")
            in
            { r | query = s }

        Choose id ->
            discover id (pick id) |> put [ ( "reveal", id ) ]

        Propose s ->
            { m | proposal = s }

        FocusTerm _ ->
            m

        Transfer _ _ ->
            m

        Import raw ->
            case D.decodeValue profileDecoder raw of
                Ok candidate ->
                    if validProfile candidate then
                        ask (Ask "replaceProfile" (Transfer "replace" (encode candidate))) m

                    else
                        notify "badProfile" m

                Err _ ->
                    notify "badProfile" m

        Submit ->
            notify "saved" { m | profile = { p | proposals = Dict.insert m.term (String.trim m.proposal) p.proposals } }
                |> saveData (List.map (\k -> ( k ++ m.term, correctionField k m )) [ "reason", "sourceRef", "usage" ])
                |> saveData (List.filter (\e -> e.id == m.term) m.terms |> List.concatMap (\e -> [ ( "version." ++ e.id, e.version ), ( "current." ++ e.id, e.ie ) ]))

        Error ->
            notify "fail" m

        Dismiss ->
            { m | toast = "" }

        Noop ->
            m


update msg m =
    let
        updated =
            change msg m

        n =
            if updated.snake.phase == Snake.Moving && (front updated /= Just (Extra "snake") || updated.menu /= Nothing || updated.dialog /= Nothing) then
                snakeAction Snake.Suspend updated

            else
                updated

        changed =
            m.profile /= n.profile

        fx =
            case msg of
                Transfer op data ->
                    transfer ( op, data )

                Confirm ->
                    case m.dialog of
                        Just (Ask _ (Transfer op data)) ->
                            transfer ( op, data )

                        _ ->
                            Cmd.none

                Uncover i ->
                    Task.perform (\now -> Run (mineAction (Mines.Open (Time.posixToMillis now) i))) Time.now

                MouseTest b ->
                    Task.perform (ClickTime b) Time.now

                FocusTerm id ->
                    Task.attempt (always Noop) (Browser.Dom.focus id)

                FocusCell ref ->
                    Task.attempt (always Noop) (Browser.Dom.focus ("cell-" ++ ref))

                Tone k ->
                    audio k n

                _ ->
                    if tmp "playing" m /= tmp "playing" n || tmp "seek" m /= tmp "seek" n || setting "volume" m /= setting "volume" n || setting "mute" m /= setting "mute" n then
                        audio
                            (if tmp "playing" n == "1" then
                                tmpDef "track" "rain" n

                             else
                                "stop"
                            )
                            n

                    else if n.toast /= m.toast && n.toast /= "" && setting "tones" n == "1" then
                        audio "test" n

                    else
                        Cmd.none
    in
    ( if changed && m.blocked then
        notify "fail" n

      else
        n
    , Cmd.batch
        [ fx
        , if front n == Just (Extra "terminal") && (front m /= front n || tmp "command" n /= tmp "command" m || tmp "termHelp" m /= tmp "termHelp" n) && n.dialog == Nothing && n.menu == Nothing then
            Task.attempt (always Noop) (Browser.Dom.focus "termInput")

          else
            Cmd.none
        , if tmp "log" m /= tmp "log" n then
            Task.attempt (always Noop) (Browser.Dom.setViewportOf "termOutput" 0 1000000)

          else
            Cmd.none
        , if front n == Just (Extra "web") && (tmp "webPane" n /= tmp "webPane" m || tmp "tab" n /= tmp "tab" m || get "url" (currentTab n) /= get "url" (currentTab m)) then
            Task.attempt (always Noop) (Browser.Dom.setViewportOf "webBody" 0 0)

          else
            Cmd.none
        , if changed && not m.blocked then
            store (encode n.profile)

          else
            Cmd.none
        ]
    )


point fn =
    D.map2 fn (D.field "clientX" D.int) (D.field "clientY" D.int)


subscriptions m =
    Sub.batch
        [ imported Import
        , feedback (\s -> Run (notify s))
        , inspect (\k -> Run (review k))
        , failed (always Error)
        , blurGame (always (Run (snakeAction Snake.Suspend)))
        , if m.snake.phase == Snake.Moving then
            Time.every (Snake.interval m.snake) (always (Run (snakeAction Snake.Step)))

          else
            Sub.none
        , if front m == Just (Extra "chess") && m.dialog == Nothing && Chess.thinking m.chess then
            Time.every 470 (always (Run (chessAction Chess.Reply)))

          else
            Sub.none
        , Time.every 1000 Tick
        , if m.held == "" then
            Sub.none

          else
            Sub.batch [ Time.every (toFloat (int (opt "repeatKey" "180" m))) (always Repeat), Events.onMouseUp (D.succeed (Run (\r -> { r | held = "" }))) ]
        , Events.onResize Resize
        , Events.onKeyDown
            (D.map
                (\k ->
                    if k == "Escape" then
                        Escape

                    else if front m == Just (Extra "snake") && m.dialog == Nothing && m.menu == Nothing && String.startsWith "Arrow" k then
                        Run (snakeAction (Snake.Turn k))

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
    case Dict.get k tiles of
        Just ( symbol, color ) ->
            span [ A.class "glyph", A.style "background-color" color, A.attribute "aria-hidden" "true" ] [ text symbol ]

        Nothing ->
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


tip m k =
    String.join "\n" (List.filter ((/=) "") [ hint m k, get ("tip." ++ k) m.ui ])


btn m k action attrs content =
    button ([ A.attribute "data-term" k, A.attribute "data-tip" (tip m k), A.attribute "aria-label" (t m k), H.onClick action ] ++ attrs) content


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
    if m.portal then
        portalView m

    else
        desktopView m


desktopView m =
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
    div
        [ A.class
            ("desktop "
                ++ cosmetics m
                ++ " "
                ++ pref.color
                ++ " "
                ++ pref.paper
                ++ " "
                ++ opt "theme" "classic" m
                ++ (if opt "focusRing" "0" m == "1" then
                        " focusRing"

                    else
                        ""
                   )
            )
        , A.style "filter" ("brightness(" ++ String.fromInt pref.light ++ "%) contrast(" ++ opt "contrast" "100" m ++ "%)")
        , A.style "font-size" (opt "fontSize" "14" m ++ "px")
        , A.style "width" (px m.w)
        , A.style "height" (px (m.h + 42))
        , H.on "mousedown" (D.succeed Background)
        , popup Nothing
        ]
        [ if tmp "inspect" m == "1" then
            button [ A.class "inspectHint", H.onClick (Run startReview) ] [ labelText m "inspectHint" ]

          else
            blank
        , box "brand" [ icon "logo", div [] [ text "Interlingue", em [] [ text "OS" ] ] ]
        , div [ A.class "shortcuts", inert ] (List.map shortcut (List.filter (\a -> installed m a && List.member (key a) (String.words "files notes calc display lex academy panel web writer sheet bin")) apps))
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
                , strong [ A.title (localDate m) ] [ text m.clock ]
                ]
            ]
        , case m.menu of
            Just Start ->
                div [ A.class "startmenu", stop "mousedown" (D.succeed Noop) ]
                    [ box "banner"
                        [ icon "logo"
                        , text
                            ("Interlingue OS  ·  "
                                ++ (if setting "reward4" m == "1" then
                                        "♞"

                                    else
                                        opt "avatar" "★" m
                                   )
                                ++ " "
                                ++ opt "profile" (t m "guest") m
                            )
                        ]
                    , box "programs" (List.map shortcut (List.filter (\a -> installed m a && not (List.member (key a) gameKeys)) apps) ++ [ strong [ A.class "gameHeading" ] [ labelText m "games" ] ] ++ List.map shortcut (List.filter (installed m) (List.map Extra gameKeys)))
                    , box "base" [ cmd m "about" (Show About), act m "reviewMode" startReview, helpButton m ]
                    ]

            Just (Context x y id) ->
                div ([ A.class "context", stop "mousedown" (D.succeed Noop) ] ++ pos (max 0 (min (m.w - 208) x)) (max 0 (min (m.h - 340) y)))
                    (case id of
                        Nothing ->
                            [ cmd m "reviewMode" (Run startReview), cmd m "files" (Launch Files), cmd m "notes" (Launch Notes), cmd m "display" (Launch Display), helpButton m, cmd m "about" (Show About) ]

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
            if List.member k [ "writer", "sheet", "paint" ] then
                (if tmp (k ++ ".dirty") m == "1" then
                    "* "

                 else
                    ""
                )
                    ++ docName k m
                    ++ " — "
                    ++ t m k

            else if a == Notes then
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
            , control "reviewMode" (Run startReview) "Aa"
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

                Extra _ ->
                    div [ A.class "suite", saveShortcut k ] [ practiceLine m k, extraView k m ]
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
                ++ (if kind f == "text" then
                        [ cmd m "writer" (Run (openFor "writer" f)), cmd m "reader" (Run (openFor "reader" f)) ]

                    else
                        []
                   )
    in
    [ cmd m "folder" (Show Create), btn m "edit.paste" Paste [ A.disabled (m.clip == Nothing) ] [ text (t m "edit.paste") ] ] ++ Maybe.withDefault [] (Maybe.map item file)


path m id =
    F.path (t m "system.computer") id m.profile.files


kind f =
    if f.body == Nothing then
        "file.folder"

    else
        fileType (Maybe.withDefault "" f.body)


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
            button [ A.classList [ ( "chosen", m.selected == f.id ), ( "cut", m.clip == Just ( True, f.id ) ) ], H.onClick (Select f.id), H.onDoubleClick (Open f.id), popup (Just f.id), A.title (f.name ++ " · " ++ count m f) ]
                [ icon
                    (if f.body == Nothing then
                        "folder"

                     else if kind f == "text" then
                        "notes"

                     else
                        kind f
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
        [ box "toolbar" [ cmd m "new" New, cmd m "file.open" (Show Pick), cmd m "file.save" Save, cmd m "file.save_as" (Show SaveAs), act m "edit.copy" (notesClipboard "copy"), act m "edit.cut" (notesClipboard "cut"), act m "edit.paste" (notesClipboard "paste") ]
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
            , captureNotes "select"
            , captureNotes "mouseup"
            , captureNotes "keyup"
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
    visualControls True m


visualControls alone m =
    let
        d =
            m.draft

        choice label keys current updatePref =
            labelView m label [ select [ H.onInput (updatePref >> Draft) ] (List.map (\k -> option [ A.value k, A.selected (current == k) ] [ text (t m k) ]) keys) ]
    in
    box "settings"
        [ div [ A.class ("preview " ++ d.paper ++ " " ++ d.color), A.style "filter" ("brightness(" ++ String.fromInt d.light ++ "%)") ] [ box "sample" [ box "title" [ text (t m "ui.window") ] ] ]
        , choice "paper" [ "hills", "sunset", "sea" ] d.paper (\v -> { d | paper = v })
        , choice "color" [ "blue", "green", "purple" ] d.color (\v -> { d | color = v })
        , labelView m "light" [ input [ A.type_ "range", A.min "45", A.max "125", A.value (String.fromInt d.light), H.onInput (\v -> Draft { d | light = Maybe.withDefault 100 (String.toInt v) }) ] [], text (String.fromInt d.light ++ "%") ]
        , if alone then
            helpButton m

          else
            blank
        , if alone then
            box "buttons" [ cmd m "settings.reset" (Draft defaults), cmd m "settings.apply" Apply ]

          else
            blank
        ]


labelView m k nodes =
    label [ A.attribute "data-term" k, A.title (hint m k) ] (span [] [ text (t m k) ] :: nodes)


validProfile candidate =
    let
        fs =
            candidate.files

        ids =
            Set.fromList (List.map .id fs)

        parents =
            Dict.fromList (List.filter (\f -> f.body == Nothing) fs |> List.map (\f -> ( f.id, f.parent )))

        rooted depth id =
            if id == 0 then
                True

            else if depth > Set.size ids then
                False

            else
                Dict.get id parents |> Maybe.map (rooted (depth + 1)) |> Maybe.withDefault False
    in
    Set.size ids == List.length fs && List.all (\f -> f.id > 0 && F.valid f.name && rooted 0 f.parent) fs && List.member candidate.pref.color [ "blue", "green", "purple" ] && List.member candidate.pref.paper [ "sea", "hills", "sunset" ] && candidate.pref.light >= 1 && candidate.pref.light <= 200


aid m =
    if m.portal || m.profile.help then
        "aid1"

    else
        opt "aid" "aid2" m


assistance k m =
    let
        p =
            m.profile
    in
    saveData [ ( "aid", k ) ] { m | profile = { p | help = k == "aid1" } } |> put [ ( "reveal", "" ), ( "quiz", "" ) ]


startReview m =
    put [ ( "inspect", flag (tmp "inspect" m /= "1") ) ] { m | menu = Nothing }


review k m =
    let
        id =
            List.filter (\e -> Lexicon.key e == k || e.ie == k) m.terms |> List.head |> Maybe.map .id |> Maybe.withDefault ""

        clean =
            put [ ( "inspect", "" ), ( "domain", "" ), ( "filter", "" ), ( "reveal", id ) ] m
    in
    if id == "" then
        launch Lex (notify "absentTerm" (change (Query k) clean))

    else
        launch Lex { clean | query = "", term = id, proposal = get id m.profile.proposals }


resultsFor q m =
    let
        filter =
            tmp "filter" m

        domain =
            tmp "domain" m

        results =
            List.filter (\e -> (domain == "" || domain == e.domain) && Learn.matches m.day m.profile.data filter e && (q == "" || Lexicon.matches q e)) m.terms
    in
    if filter == "recent" then
        List.filterMap (\id -> List.filter (\e -> e.id == id) results |> List.head) (String.words (setting "recent" m))

    else
        results


correctionField k m =
    let
        keyName =
            k ++ m.term

        context =
            if k == "usage" then
                List.filter (\e -> e.id == m.term) m.terms |> List.head |> Maybe.map .context |> Maybe.withDefault ""

            else
                ""
    in
    Dict.get keyName m.tmp |> Maybe.withDefault (opt keyName context m)


correction m e =
    let
        val k =
            correctionField k m

        part k =
            labelView m k [ field (t m k) (val k) (\v -> put [ ( k ++ e.id, v ) ]) ]

        data =
            E.object (List.map (Tuple.mapSecond E.string) [ ( "concept", e.id ), ( "version", e.version ), ( "current", e.ie ), ( "proposal", String.trim m.proposal ), ( "reason", val "reason" ), ( "source", val "sourceRef" ), ( "context", val "usage" ) ])

        absent =
            String.trim m.proposal == ""
    in
    box "correction"
        [ labelView m "proposal" [ textarea [ A.value m.proposal, H.onInput Propose ] [] ]
        , box "buttons" [ small [] [ labelText m "local" ], btn m "file.save" Submit [ A.disabled absent ] [ labelText m "file.save" ] ]
        , div []
            [ button [ H.onClick (Run (put [ ( "extended", flag (tmpDef "extended" (flag m.portal) m /= "1") ) ])) ] [ labelText m "moreInfo", text " · GitHub" ]
            , if tmpDef "extended" (flag m.portal) m /= "1" then
                blank

              else
                div [] [ p [] [ text (t m "currentTerm" ++ " · " ++ e.ie ++ " · " ++ e.id ++ " · " ++ e.version) ], part "reason", part "sourceRef", part "usage", small [] [ labelText m "privacyHint" ], line [ btn m "edit.copy" (Transfer "copy" data) [ A.disabled absent ] [ labelText m "edit.copy" ], button [ H.onClick (Transfer "github" data), A.disabled (absent || String.trim (val "reason") == "" || String.trim (val "usage") == "") ] [ text "GitHub ↗" ] ] ]
            ]
        ]


stats m =
    line (List.map (\k -> span [] [ text (t m k ++ " · " ++ num (List.length (List.filter (Learn.matches m.day m.profile.data k) m.terms))) ]) [ "seenTerms", "due", "mastered", "fav" ])


dictionary m =
    let
        results =
            resultsFor m.query m

        tr =
            t m

        item e =
            button [ A.classList [ ( "chosen", m.term == e.id ) ], H.onClick (Choose e.id) ] [ text e.ie, small [ A.attribute "aria-hidden" "true" ] [ text (tr ("domain." ++ e.domain)) ] ]

        selector k options =
            select
                [ A.attribute "aria-label"
                    (tr
                        (if k == "domain" then
                            "domain"

                         else
                            "allTerms"
                        )
                    )
                , H.onInput (\v -> Run (put [ ( k, v ) ] >> change (Query m.query)))
                ]
                (List.map (\( v, l ) -> option [ A.value v, A.selected (tmp k m == v) ] [ text (tr l) ]) options)

        domains =
            List.map .domain m.terms |> Set.fromList |> Set.toList |> List.map (\d -> ( d, "domain." ++ d ))

        proof s =
            li [] [ a [ A.target "_blank", A.rel "noreferrer", A.href s.url ] [ text s.label ] ]

        detail e =
            let
                fav =
                    "fav." ++ e.id

                show =
                    aid m == "aid1" || (aid m == "aid2" && tmp "reveal" m == e.id)
            in
            div [ A.class "definition", A.tabindex -1, A.id e.id ]
                [ line
                    [ h2 [] [ text e.ie ]
                    , span [ A.class "badge", A.title e.status ] [ labelText m "provisional" ]
                    , if m.portal then
                        blank

                      else
                        pickButton "★" (setting fav m == "1") (Run (saveData [ ( fav, flag (setting fav m /= "1") ) ]))
                    ]
                , small [] [ text (e.id ++ " · " ++ tr ("domain." ++ e.domain) ++ " · " ++ e.version) ]
                , if show then
                    div []
                        [ p [] [ text (tr "fr" ++ " · "), span [ A.lang "fr" ] [ text e.fr ] ]
                        , p [] [ text (tr "en" ++ " · "), span [ A.lang "en" ] [ text e.en ] ]
                        , p [] [ text e.definition ]
                        , if e.sample == "" then
                            p [] [ text e.context ]

                          else
                            blank
                        ]

                  else if aid m == "aid2" then
                    act m "revealHelp" (put [ ( "reveal", e.id ) ])

                  else
                    blank
                , if e.sample == "" then
                    blank

                  else
                    box "lexSample"
                        [ strong [] [ text e.sample ]
                        , p [] [ text e.context ]
                        , if m.portal then
                            blank

                          else
                            act m "lab" (put [ ( "labDomain", e.domain ), ( "labTerm", e.id ) ] >> launch (Extra "lab"))
                        ]
                , if e.variants == "" then
                    blank

                  else
                    p [] [ text (tr "variants" ++ " · " ++ e.variants) ]
                , if show && e.context == get ("notion." ++ Lexicon.key e) m.ui then
                    blank

                  else
                    p [] [ text (get ("notion." ++ Lexicon.key e) m.ui) ]
                , if show then
                    details [] [ summary [] [ text (tr "evidence" ++ " · " ++ num (List.length e.proof)) ], ul [] (List.map proof e.proof) ]

                  else
                    blank
                , if aid m == "aid3" then
                    a [ A.href "dictionary.html", A.target "_blank" ] [ labelText m "proposal" ]

                  else
                    correction m e
                ]
    in
    box "layout lexLayout"
        [ box "address"
            [ strong [] [ labelText m "browser.search" ]
            , input [ A.type_ "search", A.attribute "aria-label" (tr "browser.search"), A.placeholder (tr "search"), A.value m.query, H.onInput Query ] []
            , selector "domain" (( "", "domain" ) :: domains)
            , if m.portal then
                blank

              else
                selector "filter" (( "", "allTerms" ) :: List.map (\k -> ( k, k )) [ "recent", "fav", "seenTerms", "due", "mastered" ])
            , text (num (List.length results))
            ]
        , if m.portal then
            blank

          else
            box "lexStats" [ stats m, cmd m "lab" (Launch (Extra "lab")), a [ A.href "dictionary.html", A.target "_blank" ] [ labelText m "portalLink" ] ]
        , if List.any (\e -> e.id == m.term) results then
            button [ A.class "skipTerm", H.onClick (FocusTerm m.term) ] [ labelText m "moreInfo" ]

          else
            blank
        , box "split"
            [ box "terms" (List.map item results)
            , case List.filter (\e -> e.id == m.term) results |> List.head of
                Just e ->
                    detail e

                Nothing ->
                    div [ A.class "definition" ] [ p [] [ labelText m "none" ], a [ A.target "_blank", A.rel "noreferrer", A.href "https://github.com/macadoum/interlingue-os/issues/new?template=concept.yml" ] [ labelText m "newConcept" ] ]
            ]
        ]


portalView m =
    main_ [ A.class "publicLex blue" ]
        [ header [] [ icon "logo", strong [] [ text "Interlingue OS · ", labelText m "portalLink" ], a [ A.href "index.html" ] [ labelText m "returnDesk" ] ]
        , dictionary m
        , footer [] (a [ A.href "lexicon-license.txt" ] [ text "CC BY-SA 4.0" ] :: List.map (\ext -> a [ A.download ("interlingue." ++ ext), A.href ("interlingue." ++ ext) ] [ text (String.toUpper ext) ]) [ "json", "csv", "tbx", "po" ])
        , if m.toast == "" then
            blank

          else
            button [ A.class "toast", H.onClick Dismiss ] [ labelText m m.toast ]
        ]


cosmetics m =
    String.join " " (List.filter (\k -> setting k m == "1") (List.map (\i -> "reward" ++ num i) (List.range 1 6)))


labView m =
    let
        domain =
            tmpDef "labDomain" "hardware" m

        entries =
            List.filter (\e -> e.domain == domain && e.sample /= "") m.terms

        active =
            List.filter (\e -> e.id == tmp "labTerm" m) entries |> List.head

        tab d =
            pickButton (t m ("domain." ++ d)) (d == domain) (Run (put [ ( "labDomain", d ), ( "labTerm", "" ) ]))

        row e =
            btn m (Lexicon.key e) (Run (put [ ( "labTerm", e.id ) ] >> discover e.id)) [ A.classList [ ( "chosen", Just e == active ) ] ] [ text e.ie, strong [] [ text e.sample ] ]

        panel e =
            box "lexSample"
                [ h2 [] [ text e.ie ]
                , strong [] [ text e.sample ]
                , p [] [ text e.context ]
                , if aid m == "aid1" then
                    p [] [ text (e.fr ++ " · " ++ e.en) ]

                  else
                    blank
                , act m "lex" (lookupGame (Lexicon.key e))
                ]
    in
    shell (List.map tab (m.terms |> List.filter (\e -> e.sample /= "") |> List.map .domain |> Set.fromList |> Set.toList |> List.reverse))
        [ h2 [] [ labelText m ("domain." ++ domain) ], p [] [ labelText m "labHint" ], box "labGrid" [ box "labRows" (List.map row entries), Maybe.map panel active |> Maybe.withDefault (List.head entries |> Maybe.map panel |> Maybe.withDefault blank) ] ]


practiceIf task ok m =
    if tmp "taskId" m == task && tmp "taskSuccess" m /= "1" && ok then
        m |> learn (Learn.finishTask m.day task) |> put [ ( "taskSuccess", "1" ) ]

    else
        m


practiceLine m k =
    let
        task =
            tmp "taskId" m

        won =
            tmp "taskSuccess" m == "1"
    in
    if tmp "taskApp" m /= k || task == "" then
        blank

    else
        div [ A.classList [ ( "practiceStrip", True ), ( "solved", won ) ], A.attribute "role" "status" ]
            [ strong []
                [ text
                    (if won then
                        "✓ " ++ t m "taskDone"

                     else
                        t m "practical"
                    )
                ]
            , span [] [ labelText m ("task." ++ task) ]
            , if won then
                cmd m "academy" (Launch (Extra "academy"))

              else
                blank
            , btn m "file.close" (Run (put [ ( "taskId", "" ), ( "taskApp", "" ) ])) [] [ text "×" ]
            ]


exerciseCard m isDaily ( task, program ) =
    let
        done =
            if isDaily then
                Learn.dayDone m.day m.profile.data

            else
                Learn.practiced task m.profile.data

        start r =
            if installed r (Extra program) then
                put [ ( "taskId", task ), ( "taskApp", program ), ( "taskSuccess", "" ) ] r |> launch (Extra program)

            else
                notify "missing" r
    in
    div [ A.classList [ ( "practiceCard", True ), ( "dailyTask", isDaily ), ( "completed", done ) ], A.attribute "data-task" task ]
        [ icon program
        , div []
            [ strong []
                [ text
                    ((if done then
                        "✓ "

                      else
                        ""
                     )
                        ++ (if isDaily then
                                t m "dailyTask" ++ " · "

                            else
                                ""
                           )
                        ++ t m program
                    )
                ]
            , p [] [ labelText m ("task." ++ task) ]
            , if aid m == "aid3" then
                blank

              else
                details [ A.property "open" (E.bool (aid m == "aid1")) ] [ summary [] [ text "FR" ], p [ A.lang "fr" ] [ labelText m ("taskFr." ++ task) ] ]
            ]
        , act m
            (if done then
                "taskAgain"

             else
                "taskStart"
            )
            start
        ]


boldSalute data =
    String.indexes "Salute" (get "body" data)
        |> List.any (\i -> List.all (\j -> get "bold" (Writer.styleAt j data) == "1") (List.range i (i + 5)))


paintPractice raw r =
    let
        decoder =
            D.map3 (\k color points -> ( k, color, points )) (D.field "tool" D.string) (D.field "color" D.string) (D.field "points" (D.list D.int))

        matches shape color s =
            case D.decodeString decoder s of
                Ok ( k, ink, [ x, y, u, v ] ) ->
                    k == shape && ink == color && abs (x - u) > 3 && abs (y - v) > 3

                _ ->
                    False

        marks =
            visibleStrokes (unpackList (get "strokes" (docFields "paint" r)))

        red =
            matches "circle" "#dc3140"

        blue =
            matches "rectangle" "#165ec7"
    in
    if tmp "taskId" r == "shapes" && (red raw || blue raw) then
        practiceIf "shapes" (List.any red marks && List.any blue marks) r

    else
        r


academy m =
    let
        tab =
            tmpDef "academy" "missions" m

        tr =
            t m

        d =
            m.profile.data

        xp =
            Learn.xp d

        level =
            1 + xp // 100

        completedCount =
            List.length (List.filter (Learn.complete d) Learn.missions)

        nav k =
            pickButton (tr k) (tab == k) (Run (put [ ( "academy", k ) ]))

        metric k v =
            strong [] [ text (tr k ++ " " ++ v) ]

        badge k ok =
            span [ A.classList [ ( "stamp", True ), ( "earned", ok ) ] ]
                [ text
                    ((if ok then
                        "✓ "

                      else
                        "○ "
                     )
                        ++ tr k
                    )
                ]

        mission ms =
            let
                done =
                    Learn.complete d ms

                openApp k =
                    cmd m
                        k
                        (Launch
                            (if k == "display" then
                                Display

                             else if k == "files" then
                                Files

                             else
                                Extra k
                            )
                        )
            in
            box "card mission"
                [ h3 []
                    [ text
                        ((if done then
                            "✓ "

                          else
                            ""
                         )
                            ++ num (1 + int ms.id)
                            ++ " · "
                            ++ tr ("m" ++ ms.id)
                        )
                    ]
                , p [] [ labelText m ("ie" ++ ms.id) ]
                , if aid m == "aid3" then
                    blank

                  else
                    details [ A.property "open" (E.bool (aid m == "aid1")) ] [ summary [] [ text "FR" ], p [ A.lang "fr" ] [ labelText m ("fr" ++ ms.id) ] ]
                , line (List.map (\k -> badge ("step." ++ k) (Learn.done d k)) ms.steps)
                , line (List.map openApp ms.apps)
                ]

        reward i =
            let
                k =
                    "reward" ++ num i

                active =
                    setting k m == "1"

                cost =
                    i * 50
            in
            button [ A.classList [ ( "chosen", active ) ], A.disabled (xp < cost), H.onClick (Run (saveData [ ( k, flag (not active) ) ])) ]
                [ text
                    ((if active then
                        "✓ "

                      else
                        ""
                     )
                        ++ tr k
                        ++ " · "
                        ++ num cost
                        ++ " XP"
                    )
                ]

        progressView =
            pageBody
                [ card [ h3 [] [ labelText m "stats" ], stats m, p [] [ labelText m "dueHint" ], line [ cmd m "lex" (Launch Lex), act m "reviewMode" startReview ] ]
                , card [ h3 [] [ labelText m "achievements" ], line [ badge "firstTerm" (setting "recent" m /= ""), badge "firstMission" (completedCount > 0), badge "firstMaster" (List.any (\e -> Learn.mastered d e.id) m.terms), badge "allMissions" (completedCount == 10) ], line (List.map (\( name, ok ) -> badge name ok) (Learn.badges d)), h3 [] [ labelText m "prizes" ], line (List.map reward (List.range 1 6)) ]
                , card [ h3 [] [ labelText m "profile" ], line [ cmd m "exportProfile" (Transfer "export" (encode m.profile)), cmd m "importProfile" (Transfer "import" E.null) ] ]
                ]
    in
    box "suite studyHub"
        [ box "scoreLine" [ metric "level" (num level), Html.progress [ A.max "100", A.value (num (modBy 100 xp)), A.attribute "aria-label" (tr "level") ] [], strong [] [ text (num xp ++ " XP") ], metric "missions" (num completedCount ++ "/10") ]
        , bar (List.map nav [ "missions", "exercise", "practical", "progress" ] ++ [ choiceOf m "aid" (List.map (\k -> ( k, tr k )) [ "aid1", "aid2", "aid3" ]) (aid m) assistance ])
        , case tab of
            "progress" ->
                progressView

            "exercise" ->
                quizView m

            "practical" ->
                pageBody [ p [] [ labelText m "practiceHint" ], box "practiceList" (List.map (exerciseCard m False) Learn.practicals) ]

            _ ->
                box "missionGrid" (exerciseCard m True (Learn.daily m.day) :: List.map mission Learn.missions)
        ]


quizView m =
    let
        modes =
            if aid m == "aid3" then
                [ "functionQuiz", "interfaceQuiz", "word" ]

            else
                Learn.kinds

        quizKind =
            if List.member (tmp "quizKind" m) modes then
                tmp "quizKind" m

            else
                at 0 modes

        lang =
            tmpDef "lang" "fr" m

        start k r =
            put [ ( "quizKind", k ), ( "quiz", Learn.pick r.day r.profile.data k r.ui r.terms ), ( "answer", "" ), ( "attempt", "" ) ] r

        mode k =
            pickButton (t m k) (quizKind == k) (Run (start k))

        question e =
            let
                q =
                    Learn.question quizKind lang m.ui m.terms e

                answered =
                    tmp "answer" m /= ""

                correct s =
                    String.toLower (String.trim s) == String.toLower q.solution

                respond s r =
                    if tmp "quiz" r /= e.id || tmp "answer" r /= "" || String.trim s == "" then
                        r

                    else
                        learn (Learn.answer r.day e.id (correct s)) r |> saveData [ ( "previousQuiz", e.id ) ] |> put [ ( "answer", s ) ]

                choice s =
                    button [ H.onClick (Run (respond s)) ] [ text s ]
            in
            box "quiz"
                [ small [] [ labelText m ("domain." ++ e.domain) ]
                , h2 [] [ text q.prompt ]
                , if answered then
                    div [ A.attribute "role" "status" ]
                        [ p []
                            [ text
                                ((if correct (tmp "answer" m) then
                                    t m "rightAnswer"

                                  else
                                    t m "wrongAnswer"
                                 )
                                    ++ " · "
                                    ++ q.solution
                                )
                            ]
                        , act m "nextQuiz" (start quizKind)
                        ]

                  else if quizKind == "word" then
                    div []
                        [ if aid m == "aid1" then
                            p [] [ text e.fr ]

                          else if aid m == "aid2" then
                            details [] [ summary [] [ labelText m "revealHelp" ], text e.fr ]

                          else
                            blank
                        , Html.form [ H.onSubmit (Run (respond (tmp "attempt" m))) ] [ field (t m "word") (tmp "attempt" m) (\v -> put [ ( "attempt", v ) ]), button [ A.type_ "submit" ] [ labelText m "ok" ] ]
                        ]

                  else
                    line (List.map choice q.options)
                ]
    in
    pageBody
        [ line (List.map mode modes)
        , if List.member quizKind [ "forwardQuiz", "backQuiz" ] then
            choiceOf m "language" [ ( "fr", t m "fr" ), ( "en", t m "en" ) ] lang (\l -> put [ ( "lang", l ) ] >> start quizKind)

          else
            blank
        , card
            [ case List.filter (\e -> e.id == tmp "quiz" m) m.terms |> List.head of
                Nothing ->
                    act m "practice" (start quizKind)

                Just e ->
                    question e
            ]
        , stats m
        , p [] [ labelText m "dueHint" ]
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
            List.filter (\f -> kind f == "text") fs

        ( caption, contents, confirm ) =
            case d of
                SaveFor _ ->
                    named "file.save_as" [ labelView m "place" [ select [ H.onInput Target ] (List.map optionFor (0 :: List.map .id (List.filter (\f -> f.body == Nothing) fs))) ] ]

                PickFor k ->
                    ( t m "file.open", [ pickView k m ], False )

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

                Instructions k ->
                    ( t m k ++ " · " ++ t m "rulesGame", [ p [] [ labelText m (k ++ "Help") ] ], False )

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



-- Shared desktop actions and controls


type Event
    = Created
    | Saved
    | Sent
    | Configured
    | Downloaded
    | Calculated
    | Discovered String
    | PieceViewed String
    | CardViewed Int
    | MineWin String Int
    | MineRecord String Int
    | SnakeRecord Int


record e m =
    let
        apply =
            case e of
                Discovered id ->
                    Learn.discover id

                PieceViewed name ->
                    if name == "rook" then
                        Learn.step "piece"

                    else
                        identity

                CardViewed i ->
                    if Study.rank i == "ace" then
                        Learn.step "card"

                    else
                        identity

                MineWin k _ ->
                    Learn.award ("win." ++ k) 25

                MineRecord k _ ->
                    Learn.award ("record." ++ k) 20

                SnakeRecord _ ->
                    Learn.award "record.snake" 20

                Calculated ->
                    Learn.step "total"

                _ ->
                    identity
    in
    learn apply { m | events = List.take 40 (e :: m.events) }


learn fn m =
    let
        p =
            m.profile
    in
    { m | profile = { p | data = fn p.data } }


step k =
    learn (Learn.step k)


whenStep yes k =
    if yes then
        step k

    else
        identity


tiles =
    Dict.fromList
        [ ( "lab", ( "▦", "#126f95" ) ), ( "academy", ( "✦", "#137369" ) ), ( "chess", ( "♞", "#774829" ) ), ( "freecell", ( "♥", "#108455" ) ), ( "mines", ( "✹", "#45506a" ) ), ( "snake", ( "↝", "#225a44" ) ), ( "panel", ( "⚙", "#2875b3" ) ), ( "web", ( "◎", "#068dbe" ) ), ( "writer", ( "W", "#1251ad" ) ), ( "sheet", ( "Σ", "#0b873f" ) ), ( "mail", ( "✉", "#be7112" ) ), ( "forum", ( "¶", "#8343b3" ) ), ( "chat", ( "…", "#159980" ) ), ( "calendar", ( "31", "#ca3828" ) ), ( "media", ( "▶", "#6c48b8" ) ), ( "paint", ( "✎", "#bd3681" ) ), ( "reader", ( "R", "#bb3434" ) ), ( "terminal", ( ">_", "#132331" ) ), ( "bin", ( "♲", "#488994" ) ) ]


tmp k m =
    get k m.tmp


tmpDef k d m =
    fallback d (tmp k m)


setting k m =
    get k m.profile.data


opt k d m =
    fallback d (setting k m)


put pairs m =
    { m | tmp = set pairs m.tmp }


saveData pairs m =
    let
        p =
            m.profile
    in
    { m | profile = { p | data = set pairs p.data } }


config pairs m =
    let
        changed keys =
            List.any (\( k, v ) -> List.member k (String.words keys) && setting k m /= v) pairs
    in
    saveData pairs m
        |> record Configured
        |> whenStep (changed "layoutKey repeatKey") "keys"
        |> whenStep (changed "speed double swap cursor size") "mouse"
        |> whenStep (changed "volume mute tones") "sound"


installed m a =
    setting ("removed." ++ key a) m /= "1"


line =
    box "line"


bar =
    box "toolbar"


pageBody =
    box "pageBody"


card =
    box "card"


shell side content =
    box "split" [ box "side" side, pageBody content ]


labelText m k =
    text (t m k)


act m k fn =
    cmd m k (Run fn)


pickButton label active msg =
    button [ A.attribute "data-term" label, H.onClick msg, A.classList [ ( "chosen", active ) ] ] [ text label ]


field placeholder val fn =
    input [ A.placeholder placeholder, A.attribute "aria-label" placeholder, A.value val, H.onInput (fn >> Run) ] []


entry m k =
    field (t m k) (tmp k m) (\v -> put [ ( k, v ) ])


area m k =
    textarea [ A.value (tmp k m), A.placeholder (t m k), H.onInput (\v -> Run (put [ ( k, v ) ])) ] []


choiceOf m k choices val fn =
    labelView m k [ select [ H.onInput (fn >> Run) ] (List.map (\( v, l ) -> option [ A.selected (v == val), A.value v ] [ text l ]) choices) ]


slider m k low high val fn =
    labelView m k [ input [ A.type_ "range", A.min (num low), A.max (num high), A.value val, H.onInput (fn >> Run) ] [], text val ]


check m k enabled fn =
    labelView m k [ input [ A.type_ "checkbox", A.checked enabled, H.onCheck (fn >> Run) ] [] ]



-- The bin stores independent snapshots. Restoring allocates fresh IDs.


recycle f original m =
    let
        tree =
            List.filter (\v -> F.inside f.id v.id original.profile.files) original.profile.files

        saved =
            E.encode 0 (E.list F.encode (f :: List.filter (\v -> v.id /= f.id) tree))
    in
    saveData [ ( "bin", packList (saved :: unpackList (setting "bin" m)) ), ( "downloads", packList (List.filter (\i -> F.get (int i) tree == Nothing) (unpackList (setting "downloads" m))) ) ]
        (List.foldl
            (\k r ->
                if F.get (int (tmp (k ++ ".id") r)) tree /= Nothing then
                    put [ ( k ++ ".id", "" ), ( k ++ ".dirty", "1" ) ] r

                else
                    r
            )
            m
            [ "writer", "sheet", "paint" ]
        )
        |> (if f.body /= Nothing then
                saveData [ ( "trashed", num (List.length (unpackList (setting "bin" m)) + 1) ) ] >> step "trash"

            else
                identity
           )


adjustTrash removed target =
    if target == 0 || target == removed then
        ""

    else if target > removed then
        num (target - 1)

    else
        num target


binView m =
    let
        entries =
            unpackList (setting "bin" m)

        fs =
            m.profile.files

        item i raw =
            case D.decodeString (D.list F.decoder) raw of
                Ok (f :: rest) ->
                    let
                        dest =
                            if F.get f.parent fs == Nothing then
                                0

                            else
                                f.parent

                        name =
                            if F.named dest f.name fs == Nothing then
                                f.name

                            else
                                F.unique dest f.name fs 2

                        restore r =
                            launch Files (setFiles (F.clone (f :: rest) dest f name fs) { r | folder = dest, selected = F.next fs }) |> saveData [ ( "bin", packList (without i entries) ), ( "trashed", adjustTrash (List.length entries - i) (int (setting "trashed" r)) ) ] |> whenStep (List.length entries - i == int (setting "trashed" r) && Learn.done r.profile.data "bin") "restore"
                    in
                    card [ line [ strong [] [ text f.name ], text (path m dest), act m "file.restore" restore ] ]

                _ ->
                    blank
    in
    pageBody
        (if entries == [] then
            [ labelText m "empty" ]

         else
            cmd m "emptyBin" (Show (Ask "emptyTrash" (Run (saveData [ ( "bin", "" ), ( "trashed", "" ) ])))) :: List.indexedMap item entries
        )



-- Common virtual file format for editors


fileType body =
    if String.startsWith "IEOS/2/" body then
        let
            k =
                String.dropLeft 7 body |> String.split "\n" |> List.head |> Maybe.withDefault ""
        in
        if List.member k [ "sheet", "writer", "paint" ] then
            k

        else
            "text"

    else
        "text"


docFields k m =
    unpack (tmp (k ++ ".data") m)


docId k m =
    int (tmp (k ++ ".id") m)


docName k m =
    case F.get (docId k m) m.profile.files of
        Just f ->
            f.name

        Nothing ->
            t m "untitled"
                ++ (case k of
                        "writer" ->
                            ".ied"

                        "sheet" ->
                            ".ies"

                        _ ->
                            ".iep"
                   )


docText f =
    let
        raw =
            Maybe.withDefault "" f.body
    in
    if kind f == "writer" then
        get "body" (unpack (String.dropLeft 14 raw))

    else
        raw


loadDoc k id fields m =
    let
        reset =
            case k of
                "writer" ->
                    [ ( "undo", "" ), ( "redo", "" ), ( "selection", "" ), ( "preview", "" ), ( "writerFind", "" ), ( "typingStyle", "" ) ]

                "sheet" ->
                    [ ( "active", "A1" ), ( "sheetPage", "" ), ( "sheetUndo", "" ), ( "sheetRedo", "" ), ( "chart", "" ), ( "cellEditing", "" ) ]

                "paint" ->
                    [ ( "paintRedo", "" ), ( "paintText", "" ) ]

                _ ->
                    [ ( "page", "0" ) ]
    in
    put (( k ++ ".id", id ) :: ( k ++ ".dirty", "" ) :: ( k ++ ".data", pack fields ) :: reset) m


guardDoc k fn m =
    if tmp (k ++ ".dirty") m == "1" then
        ask (Ask "keepWork" (Run fn)) m

    else
        fn m


openFor k f m =
    let
        raw =
            Maybe.withDefault "" f.body

        fields =
            if kind f == "text" || k == "reader" then
                Dict.singleton "body" (docText f)

            else
                unpack (String.dropLeft (8 + String.length k) raw)

        ready =
            { m | dialog = Nothing, menu = Nothing }
    in
    if not (installed m (Extra k)) then
        notify "missing" ready

    else if docId k m == f.id && tmp (k ++ ".dirty") m == "1" then
        launch (Extra k) ready

    else
        guardDoc k (loadDoc k (num f.id) fields >> launch (Extra k)) ready


compatible k f =
    f.body /= Nothing && (kind f == k || (List.member k [ "writer", "reader" ] && kind f == "text") || (k == "reader" && kind f == "writer") || k == "mail")


pickView k m =
    let
        files =
            List.filter (compatible k) m.profile.files

        item f =
            button
                [ A.type_ "button"
                , H.onClick
                    (Run
                        (if k == "mail" then
                            \r -> put [ ( "attach", pack (Dict.fromList [ ( "name", f.name ), ( "raw", Maybe.withDefault "" f.body ) ]) ) ] { r | dialog = Nothing }

                         else
                            openFor k f
                        )
                    )
                ]
                [ icon
                    (if kind f == "text" then
                        "notes"

                     else
                        kind f
                    )
                , text (path m f.id)
                ]
    in
    box "picker"
        (if List.isEmpty files then
            [ labelText m "none" ]

         else
            List.map item files
        )


editDoc k fields m =
    put [ ( k ++ ".dirty", "1" ), ( k ++ ".data", pack fields ) ] m



-- Clearing a drawing can be undone locally. Older strokes stay out of the saved file.


visibleStrokes strokes =
    case strokes of
        [] ->
            []

        "clear" :: _ ->
            []

        mark :: rest ->
            mark :: visibleStrokes rest


writeDoc k f m =
    let
        fields =
            docFields k m

        data =
            if k == "paint" then
                Dict.update "strokes" (Maybe.map (unpackList >> visibleStrokes >> packList)) fields

            else
                fields

        body =
            "IEOS/2/" ++ k ++ "\n" ++ pack data

        fs =
            m.profile.files

        noteState =
            if m.doc == Just f.id then
                { m | doc = Nothing, dirty = True }

            else
                m
    in
    setFiles (F.put { f | body = Just body } fs) { noteState | folder = f.parent, selected = f.id }
        |> put [ ( k ++ ".id", num f.id ), ( k ++ ".dirty", "" ) ]
        |> (if F.get f.id fs == Nothing then
                record Created

            else
                identity
           )
        |> record Saved
        |> (if k == "paint" && visibleStrokes (unpackList (get "strokes" fields)) /= [] then
                saveData [ ( "paintSaved", "1" ) ]

            else
                identity
           )
        |> whenStep (k == "writer" && f.name == "Lettre.ied" && String.trim (get "body" (docFields k m)) /= "" && unpackList (get "marks" (docFields k m)) /= []) "letter"
        |> notify "saved"


saveNamed k name m =
    let
        fs =
            m.profile.files
    in
    if not (F.valid name) then
        { m | warning = "invalid" }

    else
        case F.named m.target name fs of
            Nothing ->
                writeDoc k (File (F.next fs) m.target name (Just "")) m

            Just f ->
                if kind f /= k && not (k == "writer" && kind f == "text") then
                    { m | warning = "invalid" }

                else if docId k m == f.id then
                    writeDoc k f m

                else
                    ask (Ask "replace" (Run (writeDoc k f))) m


saveDoc k m =
    case F.get (docId k m) m.profile.files of
        Just f ->
            if kind f == "text" && k == "writer" then
                ask (Ask "replace" (Run (writeDoc k f))) m

            else
                writeDoc k f m

        Nothing ->
            ask (SaveFor k) m


closeExtra k m =
    let
        close r =
            remove (Extra k) r
    in
    if List.member k [ "writer", "sheet", "paint" ] then
        guardDoc k (loadDoc k "" Dict.empty >> close) m

    else
        case k of
            "media" ->
                close (put [ ( "playing", "0" ) ] m)

            "web" ->
                close
                    (switchTab 0 [] m
                        |> put [ ( "cart", "" ) ]
                        |> (if setting "clearOnExit" m == "1" then
                                saveData [ ( "history", "[]" ) ]

                            else
                                identity
                           )
                    )

            "panel" ->
                close { m | held = "" }

            _ ->
                close m


extraView k m =
    if List.member k gameKeys then
        gameView k m

    else
        case k of
            "lab" ->
                labView m

            "academy" ->
                academy m

            "bin" ->
                binView m

            "calendar" ->
                calendarView m

            "media" ->
                mediaView m

            "paint" ->
                paintView m

            "reader" ->
                readerView m

            "terminal" ->
                terminalView m

            "mail" ->
                mailView m

            "forum" ->
                forumView m

            "chat" ->
                chatView m

            "web" ->
                webView m

            "writer" ->
                writerView m

            "sheet" ->
                sheetView m

            "panel" ->
                panelView m

            _ ->
                blank



-- Local control panel


virtualSize m =
    let
        ( w, h ) =
            m.viewport

        ( x, y ) =
            case setting "resolution" m of
                "800×600" ->
                    ( 800, 600 )

                "1024×768" ->
                    ( 1024, 768 )

                _ ->
                    ( w, h )

        r =
            { m | w = min x w, h = min y h - 42 }
    in
    { r | wins = List.map (fit r) r.wins }


virtualTime m now =
    Time.millisToPosix (Time.posixToMillis now + int (setting "offset" m))


pad2 n =
    String.padLeft 2 '0' (num n)


dateOf m =
    let
        months =
            [ Time.Jan, Time.Feb, Time.Mar, Time.Apr, Time.May, Time.Jun, Time.Jul, Time.Aug, Time.Sep, Time.Oct, Time.Nov, Time.Dec ]

        index =
            List.indexedMap Tuple.pair months |> List.filter (\( _, v ) -> v == Time.toMonth m.zone m.now) |> List.head |> Maybe.map Tuple.first |> Maybe.withDefault 0
    in
    String.join "-" [ num (Time.toYear m.zone m.now), pad2 (index + 1), pad2 (Time.toDay m.zone m.now) ]


dayNumber s =
    let
        parts =
            String.split "-" s

        y =
            int (at 0 parts)

        mo =
            int (at 1 parts)

        yr =
            if mo < 3 then
                y - 1

            else
                y

        mm =
            if mo < 3 then
                mo + 9

            else
                mo - 3
    in
    yr * 365 + yr // 4 - yr // 100 + yr // 400 + (153 * mm + 2) // 5 + int (at 2 parts)


minutes s =
    int (String.left 2 s) * 60 + int (String.right 2 s)


applyDate m =
    let
        days =
            dayNumber (tmpDef "date" (dateOf m) m) - dayNumber (dateOf m)

        delta =
            days * 1440 + minutes (tmpDef "hour" m.clock m) - minutes m.clock
    in
    config [ ( "offset", num (int (setting "offset" m) + delta * 60000) ) ] m |> notify "done"


localDate m =
    if setting "region" m == "EU" then
        String.split "-" (dateOf m) |> List.reverse |> String.join "."

    else
        dateOf m


dateInput k typ val =
    input [ A.type_ typ, A.value val, H.onInput (\v -> Run (put [ ( k, v ) ])) ] []


audio k m =
    sound
        ( k
        , if setting "mute" m == "1" then
            0

          else
            int (opt "volume" "35" m)
        , int (tmp "progress" m)
        )


tickExtras now m =
    let
        elapsed =
            int (tmp "progress" m) + 1

        playing =
            tmp "playing" m == "1"

        r =
            if not playing then
                m

            else if elapsed >= 60 then
                put [ ( "progress", "0" ), ( "playing", "0" ) ] m

            else
                put [ ( "progress", num elapsed ) ] m

        due raw =
            let
                event =
                    unpack raw
            in
            get "alarm" event == "1" && get "when" event == dateOf m ++ " " ++ m.clock && setting ("seen." ++ raw) m == ""
    in
    case List.filter due (unpackList (setting "agenda" m)) |> List.head of
        Nothing ->
            r

        Just raw ->
            notify (t m "reminder" ++ " · " ++ get "name" (unpack raw)) (saveData [ ( "seen." ++ raw, "1" ) ] r)


typeKey s m =
    let
        val =
            tmp "keyTest" m
    in
    put
        [ ( "keyTest"
          , if s == "⌫" then
                String.dropRight 1 val

            else
                val ++ s
          )
        ]
        m


testClick primary now m =
    let
        ms =
            Time.posixToMillis now

        isPrimary =
            primary /= (setting "swap" m == "1")

        result =
            if not isPrimary then
                "secondary"

            else if ms - m.lastClick < int (opt "double" "450" m) then
                "okClick"

            else
                "primary"
    in
    put [ ( "mouseResult", result ) ]
        { m
            | lastClick =
                if isPrimary && result == "primary" then
                    ms

                else
                    0
        }


panelView m =
    let
        categories =
            String.words "display system.keyboard system.mouse sound network system startDate language profile access account.privacy"

        section =
            tmpDef "panel" "display" m

        tab k =
            pickButton (t m k) (k == section) (Run (put [ ( "panel", k ) ]))

        range k lo hi d =
            slider m k lo hi (opt k d m) (\v -> config [ ( k, v ) ])

        toggle k =
            check m k (setting k m == "1") (\b -> config [ ( k, flag b ) ])

        choice k values =
            choiceOf m k (List.map (\v -> ( v, t m v )) values) (opt k (at 0 values) m) (\v -> config [ ( k, v ) ])

        keyboard =
            let
                rowKeys s =
                    box "keypad"
                        (List.map
                            (\c ->
                                let
                                    k =
                                        String.fromChar c
                                in
                                button
                                    [ H.on "mousedown" (D.succeed (Hold k))
                                    , H.on "mouseup" (D.succeed (Run (\r -> { r | held = "" })))
                                    , H.on "keydown"
                                        (D.map
                                            (\v ->
                                                if v == "Enter" then
                                                    Run (typeKey k)

                                                else
                                                    Noop
                                            )
                                            (D.field "key" D.string)
                                        )
                                    ]
                                    [ text k ]
                            )
                            (String.toList s)
                        )

                keys =
                    if setting "layoutKey" m == "QWERTY" then
                        [ "qwertyuiop", "asdfghjkl", "zxcvbnm" ]

                    else
                        [ "azertyuiop", "qsdfghjklm", "wxcvbn" ]
            in
            [ choice "layoutKey" [ "AZERTY", "QWERTY" ], range "repeatKey" 65 600 "180", labelText m "hold", area m "keyTest" ] ++ List.map rowKeys (keys ++ [ "áéíóúüñç⌫", "ÁÉÍÓÚÜÑÇ" ]) ++ [ line [ button [ H.onClick (Run (typeKey " ")) ] [ text "␣" ], act m "clear" (put [ ( "keyTest", "" ) ]) ], card [ strong [] [ labelText m "shortcutsKey" ], p [] [ labelText m "keys" ] ] ]

        mouse =
            let
                ( x, y ) =
                    m.mouse

                factor =
                    int (opt "speed" "100" m)

                move dx dy =
                    Run (\r -> { r | mouse = ( clamp 0 96 (dx * factor // 400), clamp 0 95 (dy * factor // 130) ) })
            in
            [ range "speed" 30 180 "100"
            , range "double" 150 1000 "450"
            , toggle "swap"
            , choice "cursor" [ "dark", "lightCursor" ]
            , range "size" 14 48 "24"
            , p [] [ labelText m "testMouse" ]
            , div [ A.class "testarea", A.style "width" "min(400px,100%)", H.on "mousemove" (D.map2 move (D.field "offsetX" D.int) (D.field "offsetY" D.int)), H.on "mousedown" (D.map (\b -> MouseTest (b == 0)) (D.field "button" D.int)), H.preventDefaultOn "contextmenu" (D.succeed ( Noop, True )) ]
                [ span
                    [ A.style "position" "absolute"
                    , A.style "pointer-events" "none"
                    , A.style "left" (num x ++ "%")
                    , A.style "top" (num y ++ "%")
                    , A.style "color"
                        (if setting "cursor" m == "lightCursor" then
                            "white"

                         else
                            "#142642"
                        )
                    , A.style "text-shadow" "0 0 3px #335"
                    , A.style "font-size" (opt "size" "24" m ++ "px")
                    ]
                    [ text "➤" ]
                ]
            , card [ labelText m (tmp "mouseResult" m) ]
            ]

        network =
            let
                net =
                    opt "network" "Biblioteca" m

                connect s r =
                    if s == "Montes" then
                        notify "weak" r

                    else if s == "Club" && tmp "account.password" r /= "saluto" then
                        notify "wrong" r

                    else
                        config [ ( "network", s ) ] r |> notify "online"

                item ( s, power ) =
                    card
                        [ line
                            [ strong [] [ text s ]
                            , labelText m "signal"
                            , text (num power ++ "%")
                            , if net == s then
                                act m "disconnect" (config [ ( "network", "offline" ) ])

                              else
                                act m "connect" (connect s)
                            ]
                        , if net == s then
                            text (t m "props" ++ " · 192.0.2.15 · Wi-Fi · " ++ num (power * 2) ++ " Mb/s")

                          else
                            blank
                        ]
            in
            [ p []
                [ labelText m
                    (if net == "offline" then
                        "offline"

                     else
                        "online"
                    )
                ]
            , input [ A.type_ "password", A.placeholder (t m "account.password"), A.value (tmp "account.password" m), H.onInput (\s -> Run (put [ ( "account.password", s ) ])) ] []
            , small [] [ labelText m "passwordHint" ]
            ]
                ++ List.map item [ ( "Biblioteca", 94 ), ( "Club", 64 ), ( "Montes", 4 ) ]

        system =
            let
                running w =
                    line
                        [ icon (key w.app)
                        , cmd m (key w.app) (Launch w.app)
                        , if w.app == Extra "panel" then
                            blank

                          else
                            cmd m "end" (Close w.app)
                        ]

                item a =
                    let
                        k =
                            key a
                    in
                    line
                        [ icon k
                        , labelText m k
                        , case a of
                            Extra _ ->
                                if List.member k [ "panel", "bin", "academy" ] then
                                    blank

                                else if installed m a then
                                    btn m "uninstall" (Run (config [ ( "removed." ++ k, "1" ) ])) [ A.disabled (window m a /= Nothing) ] [ labelText m "uninstall" ]

                                else
                                    act m "install" (config [ ( "removed." ++ k, "0" ) ])

                            _ ->
                                blank
                        ]

                used =
                    String.length (E.encode 0 (encode m.profile)) * 2
            in
            [ card [ labelText m "systemInfo" ], line [ labelText m "storage", progress [ A.max "5242880", A.value (num used) ] [], text (num used ++ " / 5242880 B") ], h3 [] [ labelText m "tasks" ], box "running" (List.map running m.wins), h3 [] [ labelText m "installed" ], box "installed" (List.map item apps) ]

        visual =
            let
                val k d =
                    tmpDef ("draft." ++ k) (opt k d m) m

                draft k v =
                    put [ ( "draft." ++ k, v ) ]

                settings =
                    [ ( "theme", "classic" ), ( "contrast", "100" ), ( "resolution", "auto" ), ( "fontSize", "14" ) ]

                options k values =
                    choiceOf m k (List.map (\v -> ( v, t m v )) values) (val k (at 0 values)) (draft k)

                apply r =
                    config (List.map (\( k, d ) -> ( k, val k d )) settings) r |> virtualSize

                reset r =
                    put (List.map (\( k, d ) -> ( "draft." ++ k, d )) settings) { r | draft = defaults }
            in
            [ div [ A.class (val "theme" "classic"), A.style "font-size" (val "fontSize" "14" ++ "px"), A.style "filter" ("contrast(" ++ val "contrast" "100" ++ "%)") ] [ visualControls False m ], options "resolution" [ "auto", "800×600", "1024×768" ], options "theme" [ "classic", "flat" ], slider m "contrast" 60 150 (val "contrast" "100") (draft "contrast"), slider m "fontSize" 12 20 (val "fontSize" "14") (draft "fontSize"), line [ act m "settings.reset" reset, act m "settings.apply" (apply >> change Apply) ] ]

        content =
            case section of
                "display" ->
                    visual

                "system.keyboard" ->
                    keyboard

                "system.mouse" ->
                    mouse

                "sound" ->
                    [ range "volume" 0 100 "35", toggle "mute", toggle "tones", cmd m "test" (Tone "test") ]

                "network" ->
                    network

                "system" ->
                    system

                "startDate" ->
                    [ card [ text (localDate m ++ "   " ++ m.clock) ], line [ dateInput "date" "date" (tmpDef "date" (dateOf m) m), dateInput "hour" "time" (tmpDef "hour" m.clock m) ], line [ act m "settings.apply" applyDate, act m "settings.reset" (config [ ( "offset", "0" ) ] >> put [ ( "date", "" ), ( "hour", "" ) ]) ] ]

                "language" ->
                    [ labelText m "dateHint", choice "region" [ "ISO", "EU" ], card [ text (localDate m) ], helpButton m ]

                "profile" ->
                    [ labelView m "name" [ field (t m "guest") (setting "profile" m) (\s -> config [ ( "profile", s ) ]) ], choice "avatar" [ "★", "◆", "☀", "☘", "♫" ], h2 [] [ text (opt "avatar" "★" m ++ " " ++ opt "profile" (t m "guest") m) ] ]

                "access" ->
                    [ toggle "focusRing", range "fontSize" 12 20 "14", range "contrast" 60 150 "100", helpButton m ]

                _ ->
                    [ p [] [ labelText m "privacyInfo" ], check m "historyOpt" (setting "historyOpt" m /= "0") (\b -> config [ ( "historyOpt", flag b ) ]), act m "clear" (saveData [ ( "history", "" ) ] >> notify "changed") ]
    in
    box "layout" [ shell (List.map tab categories) (h2 [] [ labelText m section ] :: content), box "status" [ labelText m "sim" ] ]



-- Offline web. Each tab owns its back and forward lists.


newTab home private =
    pack (Dict.fromList [ ( "url", home ), ( "private", flag private ) ])


tabs m =
    case unpackList (tmp "tabs" m) of
        [] ->
            [ newTab (opt "home" "portal" m) (setting "privateDefault" m == "1") ]

        xs ->
            xs


currentTab m =
    unpack (at (int (tmp "tab" m)) (tabs m))


siteUrl s =
    Sites.address s



-- A plain string from an older profile is still a valid history entry.


exampleVisits =
    [ ( "gazette/sala", "10:42" ), ( "meteo/marina", "10:36" ), ( "via/central/montes", "10:19" ), ( "cucina/pan", "09:54" ), ( "museo/luna", "09:31" ), ( "portal", "09:25" ) ]
        |> List.map (\( route, clock ) -> packList [ route, clock, "demo" ])


visits m =
    if Dict.member "history" m.profile.data then
        unpackList (setting "history" m)

    else
        exampleVisits


recordVisit route m =
    let
        stamp =
            dateOf m ++ " · " ++ m.clock

        items =
            packList [ route, stamp ] :: visits m
    in
    if get "private" (currentTab m) == "1" || setting "historyOpt" m == "0" || setting "network" m == "offline" then
        m

    else
        saveData [ ( "history", packList (List.take (int (opt "visitLimit" "60" m)) items) ) ] m


switchTab i xs m =
    put [ ( "tab", num i ), ( "tabs", packList xs ), ( "address", "" ), ( "typingAddress", "" ), ( "browser.search", "" ), ( "webPane", "" ), ( "visitFilter", "" ), ( "editMark", "" ), ( "markTitle", "" ) ] m


navigate action value m =
    let
        tab =
            currentTab m

        old =
            get "url" tab

        back =
            unpackList (get "back" tab)

        forward =
            unpackList (get "forward" tab)

        ( url, prev, nxt ) =
            case action of
                "back" ->
                    ( at 0 back, List.drop 1 back, old :: forward )

                "next" ->
                    ( at 0 forward, old :: back, List.drop 1 forward )

                "reload" ->
                    ( old, back, forward )

                _ ->
                    ( Sites.parse value, old :: back, [] )

        i =
            int (tmp "tab" m)

        updated =
            tab |> Dict.remove "fromCity" |> Dict.remove "toCity" |> set [ ( "url", url ), ( "back", packList (List.take 60 prev) ), ( "forward", packList nxt ) ]

        r =
            switchTab i (replaceAt i (pack updated) (tabs m)) m

        online =
            setting "network" m /= "offline"
    in
    if url == "" then
        m

    else if action == "reload" then
        notify "browser.reload" r

    else
        r
            |> whenStep (url == "library" && online) "visit"
            |> recordVisit url
            |> practiceIf "weather" (online && url == "meteo/marina")
            |> practiceIf "train" (online && action == "schedule" && url == "via/central/montes")


addFile name raw m =
    let
        fs =
            m.profile.files

        folder =
            m.folder

        dest =
            if folder == 0 || F.get folder fs /= Nothing then
                folder

            else
                0

        final =
            if F.named dest name fs == Nothing then
                name

            else
                F.unique dest name fs 2

        f =
            File (F.next fs) dest final (Just raw)
    in
    setFiles (f :: fs) { m | selected = f.id } |> record Created |> notify "saved"


download m =
    let
        r =
            addFile (t m "book" ++ ".txt") (t m "storyDoc") m

        ids =
            num r.selected :: unpackList (setting "downloads" r)
    in
    (if setting "saveDownloads" m == "0" || get "private" (currentTab m) == "1" then
        r

     else
        saveData [ ( "downloads", packList ids ) ] r |> put [ ( "webPane", "downloads" ) ]
    )
        |> record Downloaded
        |> step "download"


webView m =
    let
        tr =
            t m

        sites =
            Sites.roots

        tab =
            currentTab m

        url =
            get "url" tab

        private =
            get "private" tab == "1"

        defaultPrivate =
            setting "privateDefault" m == "1"

        index =
            int (tmp "tab" m)

        xs =
            tabs m

        go s =
            navigate "go" s

        pane =
            tmp "webPane" m

        name =
            Sites.routeTitle tr

        showPane k =
            put
                [ ( "webPane"
                  , if k == pane then
                        ""

                    else
                        k
                  )
                , ( "visitFilter", "" )
                , ( "editMark", "" )
                , ( "markTitle", "" )
                ]

        item i raw =
            let
                data =
                    unpack raw

                rest =
                    without i xs

                title =
                    (if get "private" data == "1" then
                        "◉ "

                     else
                        ""
                    )
                        ++ name (get "url" data)

                nextIndex =
                    max 0
                        (min (List.length rest - 1)
                            (if i < index then
                                index - 1

                             else
                                index
                            )
                        )
            in
            line [ pickButton title (i == index) (Run (switchTab i xs)), btn m "file.close" (Run (switchTab nextIndex rest)) [] [ text "×" ] ]

        openTab b dest =
            switchTab (List.length xs) (xs ++ [ newTab dest b ]) >> step "tab"

        home =
            opt "home" "portal" m

        nav k glyph msg enabled =
            btn m k msg [ A.type_ "button", A.disabled (not enabled) ] [ text glyph ]

        bookmarks =
            unpackList (setting "marks" m)

        names =
            unpack (setting "markNames" m)

        markName k =
            fallback (name k) (get k names)

        marked =
            List.member url bookmarks

        storeMarks ordered labels =
            saveData [ ( "marks", packList ordered ), ( "markNames", pack labels ) ] >> put [ ( "editMark", "" ), ( "markTitle", "" ) ]

        dropMark k =
            storeMarks (List.filter ((/=) k) bookmarks) (Dict.remove k names)

        toggleMark k =
            if List.member k bookmarks then
                dropMark k

            else
                step "mark" >> storeMarks (k :: bookmarks) names

        menu k =
            btn m k (Run (showPane k)) [ A.classList [ ( "chosen", k == pane ) ] ] [ labelText m k ]

        address =
            if tmp "typingAddress" m == "1" then
                tmp "address" m

            else
                siteUrl url

        site k =
            button [ H.onClick (Run (go k)), A.attribute "aria-label" (name k ++ " · " ++ siteUrl k), A.attribute "data-route" k, A.classList [ ( "item", True ), ( "currentSite", Sites.root url == k && pane == "" ) ] ]
                [ span [ A.class ("webIcon web-" ++ Sites.root k) ] [ text (Sites.symbol (Sites.root k)) ], div [] [ strong [] [ text (name k) ], small [] [ text (siteUrl k) ] ] ]

        activeFilter =
            String.toLower (tmp "visitFilter" m)

        match s =
            String.contains activeFilter (String.toLower s)

        searchField =
            field (tr "browser.search") (tmp "visitFilter" m) (\v -> put [ ( "visitFilter", v ) ])

        listing heading items =
            [ box "webManager"
                (heading
                    :: (if List.isEmpty items then
                            [ p [] [ labelText m "none" ] ]

                        else
                            items
                       )
                )
            ]

        openSaved k label stamp controls =
            box "visitRow"
                [ button [ A.class "storedLink", A.attribute "data-route" k, H.onClick (Run (go k)) ]
                    [ strong [] [ text label ]
                    , small [] [ text (siteUrl k) ]
                    , if stamp == "" then
                        blank

                      else
                        small [] [ text stamp ]
                    ]
                , line controls
                ]

        savedTab k =
            nav "browser.new_tab" "↗" (Run (openTab (private || defaultPrivate) k >> recordVisit k)) True

        rename k =
            put [ ( "editMark", k ), ( "markTitle", markName k ) ]

        editMark k =
            let
                value =
                    String.trim (tmp "markTitle" m)

                submit =
                    if value == "" then
                        Noop

                    else
                        Run (storeMarks bookmarks (Dict.insert k value names))
            in
            Html.form [ A.class "visitRow", H.onSubmit submit ]
                [ input [ A.value (tmp "markTitle" m), A.attribute "aria-label" (tr "name"), A.maxlength 70, H.onInput (\v -> Run (put [ ( "markTitle", v ) ])) ] []
                , button [ A.type_ "submit", A.disabled (value == "") ] [ labelText m "file.save" ]
                , nav "file.close" "×" (Run (put [ ( "editMark", "" ) ])) True
                ]

        bookmark k =
            if k == tmp "editMark" m then
                editMark k

            else
                openSaved k (markName k) "" [ savedTab k, nav "moveTop" "↑" (Run (storeMarks (k :: List.filter ((/=) k) bookmarks) names)) (List.head bookmarks /= Just k), act m "file.rename" (rename k), act m "file.delete" (dropMark k) ]

        history =
            visits m

        visit i raw =
            let
                parts =
                    unpackList raw

                keyName =
                    if parts == [] then
                        raw

                    else
                        at 0 parts

                stamp =
                    (if at 2 parts == "demo" then
                        tr "exampleVisit" ++ " · "

                     else
                        ""
                    )
                        ++ at 1 parts

                forget =
                    saveData [ ( "history", packList (without i history) ) ]
            in
            if match (name keyName ++ " " ++ siteUrl keyName ++ " " ++ stamp) then
                Just
                    (openSaved keyName
                        (name keyName)
                        stamp
                        [ savedTab keyName
                        , nav "browser.bookmark"
                            (if List.member keyName bookmarks then
                                "★"

                             else
                                "☆"
                            )
                            (Run (toggleMark keyName))
                            True
                        , act m "file.delete" forget
                        ]
                    )

            else
                Nothing

        clearVisits =
            cmd m "clearVisits" (Show (Ask "forgetVisits" (Run (saveData [ ( "history", "[]" ) ]))))

        sampleHistory =
            act m "exampleRestore" (saveData [ ( "history", packList (List.take (int (opt "visitLimit" "60" m)) (List.filter (\v -> at 2 (unpackList v) /= "demo") history ++ exampleVisits)) ) ])

        downloads =
            unpackList (setting "downloads" m)

        doc f =
            card [ strong [] [ text (path m f.id) ], line [ act m "writer" (openFor "writer" f), act m "reader" (openFor "reader" f), act m "files" (\r -> launch Files { r | folder = f.parent, selected = f.id }) ] ]

        preference k initial =
            check m k (opt k initial m == "1") (\b -> config [ ( k, flag b ) ])

        settings =
            [ box "webManager"
                [ h3 [] [ labelText m "home" ]
                , choiceOf m "home" (List.map (\k -> ( k, tr k )) sites) home (\v -> config [ ( "home", v ) ])
                , preference "showMarks" "1"
                , h3 [] [ labelText m "account.privacy" ]
                , p [] [ labelText m "privateInfo" ]
                , preference "privateDefault" "0"
                , preference "historyOpt" "1"
                , preference "clearOnExit" "0"
                , preference "saveDownloads" "1"
                , choiceOf m "visitLimit" (List.map (\n -> ( n, n )) [ "10", "30", "60" ]) (opt "visitLimit" "60" m) (\n -> config [ ( "visitLimit", n ), ( "history", packList (List.take (int n) history) ) ])
                , line [ clearVisits, act m "forgetDownloads" (saveData [ ( "downloads", "[]" ) ]) ]
                ]
            ]

        fromCity =
            fallback (fallback "central" (at 1 (String.split "/" url))) (get "fromCity" tab)

        toCity =
            fallback (fallback "marina" (at 2 (String.split "/" url))) (get "toCity" tab)

        station k v =
            Run (put [ ( "tabs", packList (replaceAt index (pack (Dict.insert k v tab)) xs) ) ])

        follow k =
            Run
                (navigate
                    (if String.startsWith "via/" k then
                        "schedule"

                     else
                        "go"
                    )
                    k
                )

        body =
            if setting "network" m == "offline" then
                [ p [] [ labelText m "noConnection" ], act m "network" (put [ ( "panel", "network" ) ] >> launch (Extra "panel")) ]

            else
                case url of
                    "library" ->
                        [ box "webLibrary" [ small [] [ labelText m "library" ], h2 [] [ labelText m "book" ], p [] [ text (String.left 136 (tr "storyDoc") ++ "…") ], line [ act m "readBook" (go "library/viage"), act m "browser.download" download ] ] ]

                    "library/viage" ->
                        [ box "webLibrary" [ h2 [] [ labelText m "book" ], p [] [ labelText m "storyDoc" ], act m "browser.download" download ] ]

                    "shop" ->
                        [ box "webShop" [ h2 [] [ labelText m "shop" ], line [ icon "notes", labelText m "shops", text "2 €", act m "purchase" (put [ ( "cart", num (1 + int (tmp "cart" m)) ) ]) ], card [ text (tr "cart" ++ " · " ++ num (int (tmp "cart" m) * 2) ++ " €"), act m "clear" (put [ ( "cart", "0" ) ]) ] ] ]

                    "lex" ->
                        [ h2 [] [ labelText m "lex" ], line [ entry m "browser.search", cmd m "lex" (Run (change (Query (tmp "browser.search" m)) >> launch Lex)) ] ]
                            ++ List.map
                                (\e ->
                                    card
                                        [ strong [] [ text e.ie ]
                                        , text
                                            (if aid m == "aid1" then
                                                " · " ++ e.fr ++ " / " ++ e.en ++ " · " ++ tr "provisional"

                                             else
                                                ""
                                            )
                                        ]
                                )
                                (List.take 12 (List.filter (Lexicon.matches (tmp "browser.search" m)) m.terms))

                    _ ->
                        if List.member url Sites.catalog || Sites.validTrain (String.split "/" url) then
                            [ Sites.view tr follow station fromCity toCity url ]

                        else
                            let
                                hits =
                                    List.filter (Sites.matches tr url) Sites.catalog
                            in
                            [ h2 [] [ text (tr "browser.search" ++ " · " ++ url) ] ]
                                ++ (if hits == [] then
                                        [ labelText m "noPage" ]

                                    else
                                        List.map site hits
                                   )

        contents =
            case pane of
                "browser.history" ->
                    listing (line [ searchField, clearVisits, sampleHistory ]) (List.filterMap identity (List.indexedMap visit history))

                "browser.bookmark" ->
                    listing (line [ searchField, act m "sortMarks" (storeMarks (List.sortBy (String.toLower << markName) bookmarks) names) ]) (List.map bookmark (List.filter (\k -> match (markName k ++ " " ++ siteUrl k)) bookmarks))

                "downloads" ->
                    listing (line [ act m "forgetDownloads" (saveData [ ( "downloads", "[]" ) ]), small [] [ labelText m "downloadsNote" ] ]) (List.map doc (List.filterMap (\s -> F.get (int s) m.profile.files) downloads))

                "settings.settings" ->
                    settings

                _ ->
                    body
    in
    box
        (if private then
            "layout navigator incognito"

         else
            "layout navigator"
        )
        [ box "toolbar webTabs" (List.indexedMap item xs ++ [ act m "browser.new_tab" (openTab defaultPrivate home), act m "privateTab" (openTab True home) ])
        , Html.form [ A.class "address", H.onSubmit (Run (go address)) ]
            [ nav "back" "←" (Run (navigate "back" "")) (unpackList (get "back" tab) /= [])
            , nav "next" "→" (Run (navigate "next" "")) (unpackList (get "forward" tab) /= [])
            , nav "browser.reload" "↻" (Run (navigate "reload" "")) True
            , nav "home" "⌂" (Run (go home)) True
            , input [ A.value address, A.spellcheck False, A.autocomplete False, A.attribute "aria-label" (tr "browser.address_bar"), A.placeholder (tr "browser.address_bar"), H.onInput (\v -> Run (put [ ( "address", v ), ( "typingAddress", "1" ) ])) ] []
            , button [ A.type_ "submit" ] [ labelText m "go" ]
            , nav "browser.bookmark"
                (if marked then
                    "★"

                 else
                    "☆"
                )
                (Run (toggleMark url))
                True
            ]
        , bar (List.map menu [ "browser.history", "browser.bookmark", "downloads", "settings.settings" ])
        , if setting "showMarks" m == "0" || bookmarks == [] then
            blank

          else
            box "bookmarkStrip" (List.map (\k -> button [ A.title (siteUrl k), H.onClick (Run (go k)) ] [ text ("★ " ++ markName k) ]) bookmarks)
        , box "split"
            [ box "side" (List.map site sites)
            , Keyed.node "div"
                [ A.class "pageBody", A.id "webBody" ]
                [ ( num index ++ url ++ pane
                  , box "webDocument"
                        ((if pane == "" then
                            []

                          else
                            [ h2 [] [ labelText m pane ] ]
                         )
                            ++ contents
                        )
                  )
                ]
            ]
        , box "status"
            [ labelText m
                (if private then
                    "privateInfo"

                 else
                    "sim"
                )
            ]
        ]


selection m =
    let
        parts =
            String.split ":" (tmp "selection" m)
    in
    ( int (at 0 parts), int (at 1 parts) )


writerView m =
    let
        doc =
            docFields "writer" m

        body =
            get "body" doc

        ( a, b ) =
            selection m

        current =
            pack doc

        history k =
            unpackList (tmp k m)

        push k =
            packList (List.take 35 (current :: history k))

        commit data r =
            editDoc "writer" data r |> practiceIf "bold" (boldSalute data) |> put [ ( "undo", push "undo" ), ( "redo", "" ), ( "selection", "" ), ( "typingStyle", "" ) ]

        travel k target =
            case history k of
                [] ->
                    m

                raw :: xs ->
                    editDoc "writer" (unpack raw) m |> put [ ( k, packList xs ), ( target, push target ), ( "selection", "" ), ( "typingStyle", "" ) ]

        pending =
            unpack (tmp "typingStyle" m)

        fmt k v =
            if a == b && (not (List.member k [ "list", "align" ]) || (a == String.length body && (body == "" || String.endsWith "\n" body))) then
                put [ ( "typingStyle", pack (Dict.insert k v pending) ) ]

            else
                commit (Writer.format ( a, b ) k v doc) >> put [ ( "selection", tmp "selection" m ) ]

        changed s offsets r =
            let
                cursor =
                    at 0 (String.split ":" offsets) |> int
            in
            commit (Writer.revise pending cursor s (docFields "writer" r)) r
                |> put [ ( "selection", offsets ), ( "typingStyle", pack pending ) ]

        choose k values =
            select [ A.attribute "data-term" k, A.attribute "data-tip" (tip m k), A.attribute "aria-label" (t m k), stop "input" (D.map (\v -> Run (fmt k v)) H.targetValue) ] (List.map (\v -> option [ A.selected (v == fallback (at 0 values) (get k currentStyle)), A.value v ] [ text v ]) values)

        copy cut r =
            if a == b then
                notify "bad" r

            else
                (if cut then
                    commit (Writer.splice a b "" doc) r

                 else
                    r
                )
                    |> put [ ( "clipboard", String.slice a b body ) ]
                    |> notify "edit.copy"

        needle =
            tmp "find" m

        findFrom i =
            String.indexes needle body |> List.filter (\x -> x >= i) |> List.head

        match =
            case findFrom b of
                Just i ->
                    Just i

                Nothing ->
                    findFrom 0

        search replace r =
            if needle == "" then
                r

            else
                case
                    if String.slice a b body == needle && replace then
                        Just a

                    else
                        match
                of
                    Nothing ->
                        notify "none" r

                    Just i ->
                        if replace then
                            commit (Writer.splice i (i + String.length needle) (tmp "replaceText" r) doc) r

                        else
                            put [ ( "selection", num i ++ ":" ++ num (i + String.length needle) ) ] r

        preview =
            tmp "preview" m == "1"

        scale =
            int (tmpDef "writerZoom" "100" m)

        zoom n =
            put [ ( "writerZoom", num (clamp 60 160 (scale + n)) ) ]

        showFind =
            tmp "writerFind" m == "1"

        toggleFind =
            put [ ( "writerFind", flag (not showFind) ) ]

        keepFocus =
            H.preventDefaultOn "mousedown" (D.succeed ( Noop, True ))

        tool k glyph hot active msg disabled =
            button
                [ A.attribute "data-term" k
                , A.attribute "aria-label" (t m k)
                , A.attribute "data-tip"
                    (tip m k
                        ++ (if hot == "" then
                                ""

                            else
                                "\n" ++ hot
                           )
                    )
                , A.classList [ ( "chosen", active ) ]
                , A.disabled disabled
                , keepFocus
                , stop "click" (D.succeed msg)
                ]
                [ span [ A.attribute "aria-hidden" "true" ] [ text glyph ] ]

        action k glyph hot msg =
            tool k glyph hot False msg False

        group =
            box "toolGroup"

        menu label items =
            details [] [ summary [ A.attribute "data-term" label ] [ labelText m label ], box "wordDrop" (List.map (\( k, msg ) -> cmd m k msg) items) ]

        menus =
            box "wordMenus"
                [ menu "file.file" [ ( "new", Run (guardDoc "writer" (loadDoc "writer" "" Dict.empty)) ), ( "file.open", Show (PickFor "writer") ), ( "file.save", Run (saveDoc "writer") ), ( "file.save_as", Show (SaveFor "writer") ), ( "file.print", Run (put [ ( "preview", "1" ) ] >> notify "printed") ), ( "file.close", Close (Extra "writer") ) ]
                , if preview then
                    blank

                  else
                    menu "domain.edit"
                        [ ( "edit.undo", Run (always (travel "undo" "redo")) )
                        , ( "edit.redo", Run (always (travel "redo" "undo")) )
                        , ( "edit.cut", Run (copy True) )
                        , ( "edit.copy", Run (copy False) )
                        , ( "edit.paste"
                          , Run
                                (if tmp "clipboard" m == "" then
                                    identity

                                 else
                                    pasteText
                                )
                          )
                        , ( "findPanel", Run toggleFind )
                        ]
                , menu "display" [ ( "preview", Run (put [ ( "preview", flag (not preview) ) ]) ), ( "ruler", Run (put [ ( "hideRuler", flag (tmp "hideRuler" m /= "1") ) ]) ), ( "zoomIn", Run (zoom 10) ), ( "zoomOut", Run (zoom -10) ) ]
                , if preview then
                    blank

                  else
                    menu "formatTitle" (List.map (\k -> ( k, Run (flip k) )) [ "bold", "italic", "underline", "strike", "list" ] ++ List.map (\k -> ( k, Run (fmt "align" k) )) [ "left", "center", "right" ])
                , menu "tools" [ ( "lex", Launch Lex ), ( "lab", Launch (Extra "lab") ), ( "reviewMode", Run startReview ) ]
                ]

        commands =
            box "wordTools"
                [ group [ action "new" "📄" "" (Run (guardDoc "writer" (loadDoc "writer" "" Dict.empty))), action "file.open" "📂" "" (Show (PickFor "writer")), action "file.save" "💾" "Ctrl + S" (Run (saveDoc "writer")), action "file.save_as" "✎" "Ctrl + Shift + S" (Show (SaveFor "writer")) ]
                , group [ action "file.print" "🖨" "" (Run (put [ ( "preview", "1" ) ] >> notify "printed")), tool "preview" "▤" "" preview (Run (put [ ( "preview", flag (not preview) ) ])) False ]
                , if preview then
                    blank

                  else
                    group [ tool "edit.cut" "✂" "" False (Run (copy True)) (a == b), tool "edit.copy" "▥" "" False (Run (copy False)) (a == b), tool "edit.paste" "📋" "" False (Run pasteText) (tmp "clipboard" m == "") ]
                , if preview then
                    blank

                  else
                    group [ tool "edit.undo" "↶" "Ctrl + Z" False (Run (always (travel "undo" "redo"))) (history "undo" == []), tool "edit.redo" "↷" "Ctrl + Y" False (Run (always (travel "redo" "undo"))) (history "redo" == []) ]
                , if preview then
                    blank

                  else
                    group [ tool "browser.search" "⚲" "Ctrl + F" showFind (Run toggleFind) False ]
                , select [ A.attribute "aria-label" (t m "zoom"), A.attribute "data-tip" (tip m "zoom"), H.onInput (\v -> Run (put [ ( "writerZoom", v ) ])) ] (List.map (\i -> option [ A.value (num i), A.selected (i == scale) ] [ text (num i ++ " %") ]) (List.range 6 16 |> List.map ((*) 10)))
                ]

        pasteText =
            let
                value =
                    tmp "clipboard" m

                offsets =
                    num (a + String.length value)
            in
            commit (Writer.splice a b value doc) >> put [ ( "selection", offsets ++ ":" ++ offsets ) ]

        currentStyle =
            Dict.union pending (Writer.styleAt a doc)

        enabled k =
            get k currentStyle == "1"

        flip k =
            fmt k (flag (not (enabled k)))

        toggle k glyph hot =
            tool k glyph hot (enabled k) (Run (flip k)) False

        alignment k =
            tool k "≡" "" (fallback "left" (get "align" currentStyle) == k) (Run (fmt "align" k)) False

        formatRow =
            box "wordTools formats"
                [ group [ choose "font" [ "Georgia", "Arial", "Consolas", "Verdana", "Times New Roman", "Tahoma" ], choose "fontSize" [ "18", "10", "12", "14", "16", "20", "24", "28", "32", "40", "48" ] ]
                , group [ toggle "bold" "G" "Ctrl + B", toggle "italic" "I" "Ctrl + I", toggle "underline" "S" "Ctrl + U", toggle "strike" "abc" "", input [ A.attribute "data-term" "ink", A.attribute "data-tip" (tip m "ink"), A.attribute "aria-label" (t m "ink"), A.type_ "color", A.value (fallback "#142642" (get "ink" currentStyle)), H.onInput (\v -> Run (fmt "ink" v)) ] [] ]
                , group [ alignment "left", alignment "center", alignment "right", toggle "list" "• ☰" "" ]
                ]

        shortcut s =
            case s of
                "b" ->
                    flip "bold"

                "i" ->
                    flip "italic"

                "u" ->
                    flip "underline"

                "z" ->
                    always (travel "undo" "redo")

                "y" ->
                    always (travel "redo" "undo")

                "f" ->
                    put [ ( "writerFind", "1" ) ]

                _ ->
                    identity

        editorArea =
            Html.node "ie-paper"
                [ A.class "paperDoc"
                , A.attribute "role" "textbox"
                , A.attribute "aria-multiline" "true"
                , A.attribute "aria-label" (t m "text")
                , A.attribute "aria-readonly"
                    (if preview then
                        "true"

                     else
                        "false"
                    )
                , A.attribute "contenteditable"
                    (if preview then
                        "false"

                     else
                        "plaintext-only"
                    )
                , A.property "sheetData" (E.string (E.encode 0 (E.object [ ( "runs", Writer.runs doc ), ( "font", E.string (get "font" doc) ), ( "size", E.string (get "fontSize" doc) ) ])))
                , A.property "selectionOffsets" (E.string (num a ++ ":" ++ num b))
                , A.style "text-align" (fallback "left" (get "align" doc))
                , A.style "zoom" (String.fromFloat (toFloat scale / 100))
                , stop "paperchange" (D.map2 (\s offsets -> Run (changed s offsets)) (D.at [ "detail", "text" ] D.string) (D.at [ "detail", "selection" ] D.string))
                , stop "paperselect" (D.map (\offsets -> Run (put [ ( "selection", offsets ), ( "typingStyle", "" ) ])) (D.field "detail" D.string))
                , stop "paperkey" (D.map (shortcut >> Run) (D.field "detail" D.string))
                ]
                []

        findPanel =
            if showFind && not preview then
                bar [ field (t m "browser.search") needle (\v -> put [ ( "find", v ) ]), act m "browser.search" (search False), entry m "replaceText", act m "replaceText" (search True), button [ H.onClick (Run toggleFind), A.attribute "aria-label" (t m "file.close") ] [ text "×" ] ]

            else
                blank

        metric k value =
            span [ A.attribute "data-term" k, A.attribute "data-tip" (tip m k) ] [ text value ]
    in
    box "layout wordLayout"
        [ menus
        , commands
        , if preview then
            blank

          else
            formatRow
        , findPanel
        , if tmp "hideRuler" m == "1" then
            blank

          else
            box "rulerTrack" [ div [ A.class "ruler", A.attribute "data-term" "ruler", A.attribute "data-tip" (tip m "ruler"), A.style "zoom" (String.fromFloat (toFloat scale / 100)) ] (List.range 0 16 |> List.map (\i -> span [] [ text (num i) ])) ]
        , box "paperSpace" [ editorArea ]
        , box "status wordStatus"
            [ metric "wordCount" (num (List.length (String.words body)) ++ " " ++ t m "words")
            , metric "paragraph" (t m "paragraph" ++ " " ++ num (List.length (String.lines (String.left a body))))
            , if preview then
                labelText m "printHint"

              else
                metric "formatTitle" (t m "selectHint")
            , action "zoomOut" "−" "" (Run (zoom -10))
            , text (num scale ++ " %")
            , action "zoomIn" "+" "" (Run (zoom 10))
            ]
        ]


sheetView m =
    let
        trLabel =
            t m

        book =
            docFields "sheet" m

        other =
            unpackList (get "_sheets" book)

        page =
            clamp 0 (List.length other) (int (tmp "sheetPage" m))

        doc =
            if page == 0 then
                Dict.remove "_sheets" book

            else
                unpack (at (page - 1) other)

        active =
            tmpDef "active" "A1" m

        ( x, y ) =
            Sheet.coords active

        rows =
            List.range 0 (Sheet.dimension "rows" doc - 1)

        cols =
            List.range 0 (Sheet.dimension "cols" doc - 1)

        history k =
            unpackList (tmp k m)

        push k =
            packList (List.take 25 (pack doc :: history k))

        save data =
            let
                updated =
                    if page == 0 then
                        if List.isEmpty other then
                            data

                        else
                            Dict.insert "_sheets" (packList other) data

                    else
                        Dict.insert "_sheets" (packList (replaceAt (page - 1) (pack data) other)) book
            in
            editDoc "sheet" updated

        commit data =
            save data >> put [ ( "sheetUndo", push "sheetUndo" ), ( "sheetRedo", "" ) ]

        travel keyName target r =
            case history keyName of
                [] ->
                    r

                prev :: rest ->
                    let
                        prior =
                            unpack prev

                        ref =
                            Sheet.address (min x (Sheet.dimension "cols" prior - 1)) (min y (Sheet.dimension "rows" prior - 1))
                    in
                    save prior r
                        |> put
                            [ ( keyName, packList rest )
                            , ( target, push target )
                            , ( "active", ref )
                            , ( "cellEditing"
                              , if tmp "cellEditing" m == ref then
                                    ref

                                else
                                    ""
                              )
                            ]

        undo =
            travel "sheetUndo" "sheetRedo"

        redo =
            travel "sheetRedo" "sheetUndo"

        switch i =
            put [ ( "sheetPage", num i ), ( "active", "A1" ), ( "sheetUndo", "" ), ( "sheetRedo", "" ), ( "chart", "" ), ( "cellEditing", "" ) ]

        addPage =
            editDoc "sheet" (Dict.insert "_sheets" (packList (other ++ [ "{}" ])) book) >> switch (List.length other + 1)

        changePage i =
            let
                name =
                    trLabel "worksheet" ++ " " ++ num (i + 1)
            in
            button
                [ A.attribute "data-term" name
                , A.attribute "data-tip" (tip m "worksheet")
                , A.classList [ ( "chosen", page == i ) ]
                , H.onClick
                    (if page == i then
                        Noop

                     else
                        Run (switch i)
                    )
                ]
                [ text name ]

        updateCell k v r =
            let
                data =
                    Dict.insert k v doc

                result =
                    commit data r |> practiceIf "sum" (List.member k [ "A1", "A2", "A3" ] && get "A1" data == "8" && get "A2" data == "12" && List.member (String.toUpper (String.replace " " "" (get "A3" data))) [ "=A1+A2", "=A2+A1", "=SUM(A1:A2)", "=SUMMA(A1:A2)" ] && Sheet.evaluate data "A3" == "20")
            in
            if List.member k [ "A1", "A2" ] && String.toFloat v /= Nothing then
                step "number" result

            else if k == "A3" && List.member (String.toUpper (String.replace " " "" v)) [ "=SUM(A1:A2)", "=SUMMA(A1:A2)", "=AVERAGE(A1:A2)", "=MEDIE(A1:A2)" ] && List.all (\ref -> String.toFloat (get ref data) /= Nothing) [ "A1", "A2" ] && Sheet.evaluate data k /= "#ERR" then
                record Calculated result

            else
                result

        move axis delta =
            commit
                (Sheet.shift axis
                    (if axis == "cols" then
                        x

                     else
                        y
                    )
                    delta
                    doc
                )
                >> put [ ( "active", "A1" ), ( "cellEditing", "" ) ]

        cursor i j keyName shiftKey start end value =
            let
                focus u v =
                    ( FocusCell (Sheet.address (modBy (List.length cols) u) (modBy (List.length rows) v)), True )

                stepBy =
                    if shiftKey then
                        -1

                    else
                        1
            in
            case keyName of
                "Enter" ->
                    focus i (j + stepBy)

                "ArrowLeft" ->
                    if start == 0 && end == 0 then
                        focus (i - 1) j

                    else
                        ( Noop, False )

                "ArrowRight" ->
                    if start == end && end == String.length value then
                        focus (i + 1) j

                    else
                        ( Noop, False )

                "ArrowDown" ->
                    focus i (j + 1)

                "ArrowUp" ->
                    focus i (j - 1)

                _ ->
                    ( Noop, False )

        cell j i =
            let
                ref =
                    Sheet.address i j

                value =
                    Sheet.evaluate doc ref

                attr k =
                    get (ref ++ ":" ++ k) doc

                numeric =
                    String.toFloat value /= Nothing

                alignment =
                    fallback
                        (if numeric then
                            "right"

                         else
                            "left"
                        )
                        (attr "align")
            in
            td [ A.classList [ ( "active", ref == active ), ( "cellError", value == "#ERR" ) ] ]
                [ input
                    [ A.id ("cell-" ++ ref)
                    , A.attribute "aria-label" ref
                    , A.autocomplete False
                    , A.spellcheck False
                    , A.value
                        (if tmp "cellEditing" m == ref then
                            get ref doc

                         else
                            value
                        )
                    , A.style "text-align" alignment
                    , A.style "font-family" (fallback "Arial" (attr "font"))
                    , A.style "font-size" (fallback "14" (attr "size") ++ "px")
                    , A.style "font-weight"
                        (if attr "bold" == "1" then
                            "bold"

                         else
                            "normal"
                        )
                    , A.style "font-style"
                        (if attr "italic" == "1" then
                            "italic"

                         else
                            "normal"
                        )
                    , A.style "text-decoration"
                        (if attr "underline" == "1" then
                            "underline"

                         else
                            "none"
                        )
                    , A.style "color" (fallback "#142642" (attr "color"))
                    , A.style "background-color" (fallback "#ffffff" (attr "fill"))
                    , stop "focus" (D.succeed (Run (put [ ( "active", ref ), ( "cellEditing", ref ) ])))
                    , stop "blur" (D.succeed (Run (put [ ( "cellEditing", "" ) ])))
                    , stop "input" (D.map (\v -> Run (updateCell ref v)) H.targetValue)
                    , H.preventDefaultOn "keydown" (D.map5 (cursor i j) (D.field "key" D.string) (D.field "shiftKey" D.bool) (D.at [ "target", "selectionStart" ] D.int) (D.at [ "target", "selectionEnd" ] D.int) H.targetValue)
                    ]
                    []
                ]

        row j =
            tr [] (th [ A.classList [ ( "currentHead", j == y ) ] ] [ text (num (j + 1)) ] :: List.map (cell j) cols)

        col i =
            th [ A.classList [ ( "currentHead", i == x ) ] ] [ text (String.left 1 (Sheet.address i 0)) ]

        tool k axis delta =
            let
                label =
                    trLabel k
                        ++ (if delta == 1 then
                                " +"

                            else
                                " −"
                           )

                add =
                    delta == 1

                limit =
                    if axis == "rows" then
                        80

                    else
                        26

                size =
                    Sheet.dimension axis doc
            in
            button
                [ A.attribute "data-term" k
                , A.attribute "aria-label" label
                , A.attribute "data-tip"
                    (trLabel
                        (if add then
                            "insert"

                         else
                            "file.delete"
                        )
                        ++ " · "
                        ++ hint m k
                    )
                , A.disabled
                    (if add then
                        size >= limit

                     else
                        size <= 1
                    )
                , stop "click" (D.succeed (Run (move axis delta)))
                ]
                [ text label ]

        aggregate fn =
            let
                values =
                    List.reverse (List.take y rows)

                start =
                    values |> List.filter (\j -> String.toFloat (Sheet.evaluate doc (Sheet.address x j)) == Nothing) |> List.head |> Maybe.map ((+) 1) |> Maybe.withDefault 0
            in
            if start >= y then
                notify "bad"

            else
                updateCell active ("=" ++ fn ++ "(" ++ Sheet.address x start ++ ":" ++ Sheet.address x (y - 1) ++ ")")

        graph =
            tmp "chart" m == "1"

        gridLines =
            tmp "noGrid" m /= "1"

        showChart =
            put [ ( "chart", flag (not graph) ) ]

        current =
            Sheet.evaluate doc active

        dataRows =
            List.filterMap
                (\j ->
                    let
                        ref =
                            Sheet.address x j
                    in
                    String.toFloat (Sheet.evaluate doc ref) |> Maybe.map (Tuple.pair ref)
                )
                rows

        peak =
            Maybe.withDefault 1 (List.maximum (List.map (abs << Tuple.second) dataRows))

        plot ( ref, v ) =
            line [ strong [] [ text ref ], div [ A.class "plot", A.style "width" (String.fromFloat (abs v * 68 / max 0.000001 peak) ++ "%") ] [], text (String.fromFloat v) ]

        sample =
            let
                head i value =
                    [ ( i ++ "1", trLabel value ), ( i ++ "1:fill", "#176e52" ), ( i ++ "1:color", "#ffffff" ), ( i ++ "1:bold", "1" ) ]

                item j label countItems cost =
                    [ ( "A" ++ j, trLabel label ), ( "B" ++ j, countItems ), ( "C" ++ j, cost ), ( "D" ++ j, "=B" ++ j ++ "*C" ++ j ) ]
            in
            commit (Dict.fromList (head "A" "tableCat" ++ head "B" "quantity" ++ head "C" "costLabel" ++ head "D" "totalLabel" ++ item "2" "rent" "1" "420" ++ item "3" "travelCost" "4" "35" ++ item "4" "supplies" "3" "18" ++ [ ( "A5", trLabel "totalLabel" ), ( "D5", "=SUMMA(D2:D4)" ), ( "D5:bold", "1" ), ( "D5:fill", "#d3eddf" ), ( "A5:bold", "1" ) ])) >> put [ ( "active", "D5" ), ( "chart", "" ) ]

        style k =
            get (active ++ ":" ++ k) doc

        fmt k value =
            commit (Dict.insert (active ++ ":" ++ k) value doc)

        group =
            box "toolGroup"

        sheetIcon k glyph message chosen disabled =
            btn m k message [ A.disabled disabled, A.classList [ ( "chosen", chosen ) ] ] [ span [] [ text glyph ] ]

        action k glyph msg =
            sheetIcon k glyph msg False False

        toggle k glyph =
            sheetIcon k glyph (Run (fmt k (flag (style k /= "1")))) (style k == "1") False

        align k =
            sheetIcon k
                "≡"
                (Run (fmt "align" k))
                (fallback
                    (if String.toFloat current == Nothing then
                        "left"

                     else
                        "right"
                    )
                    (style "align")
                    == k
                )
                False

        attrs k name =
            [ A.attribute "data-term" name, A.attribute "data-tip" (tip m name), A.attribute "aria-label" (trLabel name), H.onInput (\v -> Run (fmt k v)) ]

        choose k name defaultValue choices =
            select (attrs k name) (List.map (\v -> option [ A.value v, A.selected (fallback defaultValue (style k) == v) ] [ text v ]) choices)

        color k name defaultValue =
            input (A.type_ "color" :: A.value (fallback defaultValue (style k)) :: attrs k name) []

        commands =
            box "wordTools"
                [ group [ action "new" "📄" (Run (guardDoc "sheet" (loadDoc "sheet" "" Dict.empty))), action "file.open" "📂" (Show (PickFor "sheet")), action "file.save" "💾" (Run (saveDoc "sheet")), action "file.save_as" "✎" (Show (SaveFor "sheet")) ]
                , group [ sheetIcon "edit.undo" "↶" (Run undo) False (history "sheetUndo" == []), sheetIcon "edit.redo" "↷" (Run redo) False (history "sheetRedo" == []), action "clearCell" "⌫" (Run (updateCell active "")) ]
                , group [ tool "row" "rows" 1, tool "row" "rows" -1, tool "column" "cols" 1, tool "column" "cols" -1 ]
                , group [ sheetIcon "gridlines" "▦" (Run (put [ ( "noGrid", flag gridLines ) ])) gridLines False, sheetIcon "chart" "📊" (Run showChart) graph False ]
                , cmd m
                    "tableSample"
                    (if Dict.isEmpty doc then
                        Run sample

                     else
                        Show (Ask "sampleQuestion" (Run sample))
                    )
                ]

        formats =
            box "wordTools formats"
                [ group [ choose "font" "font" "Arial" [ "Arial", "Georgia", "Consolas", "Verdana", "Tahoma" ], choose "size" "fontSize" "14" [ "10", "12", "14", "16", "18", "20", "24", "28", "32" ] ]
                , group [ toggle "bold" "G", toggle "italic" "I", toggle "underline" "S", color "color" "ink" "#142642", color "fill" "bgCell" "#ffffff" ]
                , group (List.map align [ "left", "center", "right" ])
                , group [ action "sum" "Σ" (Run (aggregate "SUMMA")), act m "avg" (aggregate "MEDIE"), act m "minimum" (aggregate "MIN"), act m "maximum" (aggregate "MAX") ]
                ]

        formula =
            box "formulaLine"
                [ strong [] [ text active ]
                , em [ A.attribute "data-tip" (tip m "formulaBar") ] [ text "ƒx" ]
                , input
                    [ A.attribute "aria-label" (trLabel "formulaBar")
                    , A.attribute "data-tip" (tip m "formulaBar")
                    , A.value (get active doc)
                    , H.onInput (\v -> Run (updateCell active v))
                    , H.preventDefaultOn "keydown"
                        (D.map
                            (\v ->
                                if v == "Enter" then
                                    ( FocusCell active, True )

                                else
                                    ( Noop, False )
                            )
                            (D.field "key" D.string)
                        )
                    ]
                    []
                , output [] [ text current ]
                ]
    in
    div
        [ A.class "layout calcBook"
        , H.preventDefaultOn "keydown"
            (D.map3
                (\ctrl shiftKey k ->
                    if ctrl then
                        case String.toLower k of
                            "z" ->
                                ( Run
                                    (if shiftKey then
                                        redo

                                     else
                                        undo
                                    )
                                , True
                                )

                            "y" ->
                                ( Run redo, True )

                            "b" ->
                                ( Run (fmt "bold" (flag (style "bold" /= "1"))), True )

                            "i" ->
                                ( Run (fmt "italic" (flag (style "italic" /= "1"))), True )

                            "u" ->
                                ( Run (fmt "underline" (flag (style "underline" /= "1"))), True )

                            _ ->
                                ( Noop, False )

                    else
                        ( Noop, False )
                )
                (D.field "ctrlKey" D.bool)
                (D.field "shiftKey" D.bool)
                (D.field "key" D.string)
            )
        ]
        [ commands
        , formats
        , formula
        , box "sheetBody"
            [ box
                (if gridLines then
                    "grid"

                 else
                    "grid noGrid"
                )
                [ table [] [ thead [] [ tr [] (th [] [ text "◢" ] :: List.map col cols) ], tbody [] (List.map row rows) ] ]
            , if graph then
                box "chartPane"
                    (line [ strong [] [ text (trLabel "chart" ++ " · " ++ String.left 1 active) ], action "file.close" "×" (Run showChart) ]
                        :: (if List.isEmpty dataRows then
                                [ labelText m "none" ]

                            else
                                List.map plot dataRows
                           )
                    )

              else
                blank
            ]
        , box "sheetTabs" (List.map changePage (List.range 0 (List.length other)) ++ [ action "addSheet" "+" (Run addPage) ])
        , box "status" [ strong [] [ labelText m "tableReady" ], span [] [ labelText m "formulaHint" ], span [] [ text (num (List.length rows) ++ " × " ++ num (List.length cols)) ] ]
        ]



-- Messages are local snapshots. An attachment keeps its original bytes.


userName m =
    opt "avatar" "★" m ++ " " ++ opt "profile" (t m "guest") m


mailItems m =
    let
        sample from to subject body =
            pack (Dict.fromList [ ( "box", "inbox" ), ( "from", from ), ( "recipient", to ), ( "subject", t m subject ), ( "body", t m body ) ])
    in
    if setting "letters" m == "" then
        [ sample "Anna <anna@club.ie>" "yo@club.ie,leo@club.ie" "invite" "inviteBody", sample "Leo <leo@club.ie>" "yo@club.ie" "introSubject" "mailIntro" ]

    else
        unpackList (setting "letters" m)


mailView m =
    let
        letters =
            mailItems m

        section =
            tmpDef "mailFolder" "inbox" m

        active =
            int (tmpDef "letter" "-1" m)

        selected =
            unpack (at active letters)

        folders =
            [ "inbox", "sent", "mail.draft", "bin" ]

        switch k =
            put [ ( "mailFolder", k ), ( "letter", "-1" ), ( "writing", "" ) ]

        tab k =
            pickButton (t m k) (section == k) (Run (switch k))

        reset draftId to subject body attach =
            put [ ( "writing", "1" ), ( "draftId", draftId ), ( "recipient", to ), ( "subject", subject ), ( "mail.message", body ), ( "attach", attach ) ]

        save boxName r =
            let
                to =
                    String.trim (tmp "recipient" r)

                subject =
                    String.trim (tmp "subject" r)

                letter =
                    pack (Dict.fromList [ ( "box", boxName ), ( "from", "yo@club.ie" ), ( "recipient", to ), ( "subject", subject ), ( "body", tmp "mail.message" r ), ( "attach", tmp "attach" r ) ])

                remaining =
                    if tmp "draftId" r == "" then
                        letters

                    else
                        without (int (tmp "draftId" r)) letters

                sent =
                    boxName == "sent"
            in
            if sent && (to == "" || subject == "") then
                notify "noAddress" r

            else
                saveData [ ( "letters", packList (letter :: remaining) ) ] r
                    |> switch boxName
                    |> put [ ( "letter", "0" ) ]
                    |> (if sent then
                            record Sent >> whenStep (String.trim (tmp "mail.message" r) /= "" && tmp "attach" r /= "") "postMail" >> notify "sent"

                        else
                            notify "savedDraft"
                       )

        move k =
            saveData
                [ ( "letters"
                  , packList
                        (if k == "" then
                            without active letters

                         else
                            replaceAt active (pack (Dict.insert "box" k selected)) letters
                        )
                  )
                ]
                >> switch section

        item i raw =
            let
                letter =
                    unpack raw

                destination =
                    get "recipient" letter

                subject =
                    get "subject" letter

                action =
                    if section == "mail.draft" then
                        reset (num i) destination subject (get "body" letter) (get "attach" letter)

                    else
                        put [ ( "letter", num i ), ( "writing", "" ) ]
            in
            if get "box" letter == section then
                Just
                    (button [ A.classList [ ( "item", True ), ( "chosen", i == active ) ], H.onClick (Run action) ]
                        [ icon "mail"
                        , strong [] [ text (fallback (t m "mail.draft") subject) ]
                        , text
                            (if section == "sent" then
                                destination

                             else
                                get "from" letter
                            )
                        ]
                    )

            else
                Nothing

        items =
            List.filterMap identity (List.indexedMap item letters)

        editPane =
            [ labelView m "recipient" [ entry m "recipient" ]
            , labelView m "subject" [ entry m "subject" ]
            , area m "mail.message"
            , line
                [ cmd m "attach" (Show (PickFor "mail"))
                , text (get "name" (unpack (tmp "attach" m)))
                , if tmp "attach" m == "" then
                    blank

                  else
                    act m "file.delete" (put [ ( "attach", "" ) ])
                ]
            , line [ act m "mail.send" (save "sent"), act m "mail.draft" (save "mail.draft"), act m "dialog.cancel" (switch section) ]
            ]

        attachment =
            unpack (get "attach" selected)

        reply all forward =
            let
                from =
                    get "from" selected

                others =
                    String.split "," (get "recipient" selected) |> List.map String.trim |> List.filter ((/=) "yo@club.ie")

                to =
                    if forward then
                        ""

                    else if all then
                        String.join ", " (from :: others)

                    else
                        from
            in
            reset ""
                to
                ((if forward then
                    "→ "

                  else
                    "↩ "
                 )
                    ++ get "subject" selected
                )
                ("\n\n> " ++ String.replace "\n" "\n> " (get "body" selected))
                (if forward then
                    get "attach" selected

                 else
                    ""
                )

        detail =
            if active < 0 then
                []

            else
                [ card
                    [ h3 [] [ text (get "subject" selected) ]
                    , text (get "from" selected ++ " → " ++ get "recipient" selected)
                    , p [] [ text (get "body" selected) ]
                    , if Dict.isEmpty attachment then
                        blank

                      else
                        line [ labelText m "mail.attachment", text (get "name" attachment), act m "browser.download" (addFile (get "name" attachment) (get "raw" attachment) >> record Downloaded) ]
                    , if section == "bin" then
                        line
                            [ act m
                                "file.restore"
                                (move
                                    (if get "from" selected == "yo@club.ie" then
                                        "sent"

                                     else
                                        "inbox"
                                    )
                                )
                            , cmd m "file.delete" (Show (Ask "removal" (Run (move ""))))
                            ]

                      else
                        line [ act m "mail.reply" (reply False False), act m "replyAll" (reply True False), act m "mail.forward" (reply False True), act m "file.delete" (move "bin") ]
                    ]
                ]
    in
    box "layout"
        [ bar [ act m "compose" (reset "" "" "" "" "") ]
        , shell (List.map tab folders)
            (if tmp "writing" m == "1" then
                editPane

             else if List.isEmpty items then
                [ labelText m "noMail" ]

             else
                items ++ detail
            )
        , box "status" [ labelText m "sim" ]
        ]


forumPosts m =
    let
        sample id parent topic body author =
            pack
                (Dict.fromList
                    [ ( "id", id )
                    , ( "parent", parent )
                    , ( "topic", t m topic )
                    , ( "category"
                      , if id == "3" then
                            "discussion"

                        else
                            "learn"
                      )
                    , ( "body", t m body )
                    , ( "by", author )
                    ]
                )
    in
    if setting "posts" m == "" then
        [ sample "1" "" "topicTitle" "topicBody" "Anna", sample "2" "1" "" "topicReply" "Leo", sample "3" "" "forum" "forumIntro" "Leo" ]

    else
        unpackList (setting "posts" m)


forumView m =
    let
        posts =
            List.map unpack (forumPosts m)

        section =
            tmpDef "category" "learn" m

        current =
            tmp "topicId" m

        changeSection k =
            put [ ( "category", k ), ( "topicId", "" ), ( "composePost", "" ) ]

        tab k =
            pickButton (t m k) (section == k) (Run (changeSection k))

        choose id =
            put [ ( "topicId", id ), ( "composePost", "" ) ]

        compose id title body =
            put [ ( "composePost", "1" ), ( "editId", id ), ( "topic", title ), ( "post", body ), ( "postPreview", "" ) ]

        root id =
            List.filter (\v -> get "id" v == id) posts |> List.head |> Maybe.withDefault Dict.empty

        topicRow v =
            button [ A.class "item", H.onClick (Run (choose (get "id" v))) ] [ icon "forum", strong [] [ text (get "topic" v) ], text (get "by" v) ]

        author v =
            if get "own" v == "1" then
                userName m

            else
                get "by" v

        savePosts xs =
            saveData [ ( "posts", packList (List.map pack xs) ) ]

        publish r =
            let
                editing =
                    tmp "editId" r

                id =
                    if editing == "" then
                        num (1 + List.foldl (\v n -> max n (int (get "id" v))) 0 posts)

                    else
                        editing

                parent =
                    if editing == "" then
                        current

                    else
                        get "parent" (root editing)

                body =
                    String.trim (tmp "post" r)

                title =
                    String.trim (tmp "topic" r)

                post =
                    Dict.fromList [ ( "id", id ), ( "parent", parent ), ( "topic", title ), ( "body", body ), ( "category", section ), ( "own", "1" ) ]

                result =
                    if editing == "" then
                        posts ++ [ post ]

                    else
                        List.map
                            (\v ->
                                if get "id" v == id then
                                    post

                                else
                                    v
                            )
                            posts
            in
            if body == "" || (parent == "" && title == "") then
                notify "bad" r

            else
                savePosts result r |> choose (fallback id parent) |> whenStep (editing == "" && parent == "") "topic" |> whenStep (editing == "" && parent /= "" && tmp "quoted" r /= "" && String.startsWith (tmp "quoted" r) body && String.trim (String.dropLeft (String.length (tmp "quoted" r)) body) /= "") "reply" |> put [ ( "quoted", "" ) ] |> record Sent |> notify "saved"

        postView v =
            let
                id =
                    get "id" v

                body =
                    get "body" v

                removePost =
                    savePosts (List.filter (\p -> get "id" p /= id && get "parent" p /= id) posts) >> choose (get "parent" v)
            in
            card
                [ strong [] [ text (author v) ]
                , p [] [ text body ]
                , line
                    ([ act m "quote" (compose "" "" ("> " ++ body ++ "\n\n") >> put [ ( "quoted", "> " ++ body ) ]) ]
                        ++ (if get "own" v == "1" then
                                [ act m "edit" (compose id (get "topic" v) body), cmd m "file.delete" (Show (Ask "removal" (Run removePost))) ]

                            else
                                []
                           )
                    )
                ]

        writing =
            tmp "composePost" m == "1"

        profile =
            section == "profile"

        postsHere =
            List.filter (\v -> get "parent" v == "" && get "category" v == section) posts

        thread =
            List.filter (\v -> get "id" v == current || get "parent" v == current) posts

        content =
            if profile then
                [ h2 [] [ text (userName m) ], act m "settings.preferences" (put [ ( "panel", "profile" ) ] >> launch (Extra "panel")), check m "latest" (setting "latest" m == "1") (\b -> config [ ( "latest", flag b ) ]), h3 [] [ labelText m "userPost" ] ] ++ List.map (\v -> button [ A.class "item", H.onClick (Run (changeSection (get "category" v) >> choose (fallback (get "id" v) (get "parent" v)))) ] [ text (get "body" v) ]) (List.filter (\v -> get "own" v == "1") posts)

            else if writing then
                [ if current == "" || tmp "editId" m == current then
                    entry m "topic"

                  else
                    blank
                , area m "post"
                , line [ act m "preview" (put [ ( "postPreview", "1" ) ]), act m "publish" publish, act m "dialog.cancel" (choose current) ]
                , if tmp "postPreview" m == "1" then
                    card [ strong [] [ text (userName m ++ " · " ++ tmp "topic" m) ], p [] [ text (tmp "post" m) ] ]

                  else
                    blank
                ]

            else if current == "" then
                act m "newTopic" (compose "" "" "")
                    :: List.map topicRow
                        (if setting "latest" m == "1" then
                            List.reverse postsHere

                         else
                            postsHere
                        )

            else
                [ line [ act m "back" (choose ""), act m "mail.reply" (compose "" "" "") ], h2 [] [ text (get "topic" (root current)) ] ] ++ List.map postView thread
    in
    box "layout" [ shell (List.map tab [ "learn", "discussion", "profile" ]) content, box "status" [ labelText m "sim" ] ]


chatView m =
    let
        who =
            tmpDef "contact" "Anna" m

        id =
            "chat." ++ who

        lines =
            unpackList (setting id m)

        send r =
            if String.trim (tmp "chatText" r) == "" then
                r

            else
                saveData
                    [ ( id
                      , packList
                            (lines
                                ++ [ userName r ++ " · " ++ tmp "chatText" r
                                   , who
                                        ++ " · "
                                        ++ t r
                                            (if modBy 4 (List.length lines) == 0 then
                                                "response"

                                             else
                                                "thanks"
                                            )
                                   ]
                            )
                      )
                    ]
                    r
                    |> put [ ( "chatText", "" ) ]
                    |> record Sent

        contact name =
            pickButton name (name == who) (Run (put [ ( "contact", name ) ]))
    in
    box "layout" [ shell (h3 [] [ labelText m "contacts" ] :: List.map contact [ "Anna", "Leo", "Eva" ]) (List.map (\s -> card [ text s ]) (List.reverse ((who ++ " · " ++ t m "greeting") :: lines))), Html.form [ A.class "address", H.onSubmit (Run send) ] [ field (t m "mail.message") (tmp "chatText" m) (\v -> put [ ( "chatText", v ) ]), button [ A.type_ "submit" ] [ labelText m "mail.send" ] ], box "status" [ labelText m "sim" ] ]



-- Smaller accessories


calendarView m =
    let
        date =
            tmpDef "day" (dateOf m) m

        month =
            String.left 7 date

        monthDay i =
            month ++ "-" ++ pad2 i

        nextMonth =
            if String.right 2 month == "12" then
                num (int (String.left 4 month) + 1) ++ "-01-01"

            else
                String.left 5 month ++ pad2 (int (String.right 2 month) + 1) ++ "-01"

        days =
            dayNumber nextMonth - dayNumber (monthDay 1)

        gap =
            modBy 7 (dayNumber (monthDay 1) - dayNumber "2024-01-01")

        agenda =
            unpackList (setting "agenda" m)

        day i =
            let
                d =
                    monthDay i

                mark =
                    List.any (\v -> String.startsWith d (get "when" (unpack v))) agenda
            in
            pickButton
                (num i
                    ++ (if mark then
                            " •"

                        else
                            ""
                       )
                )
                (d == date)
                (Run (put [ ( "day", d ) ]))

        add r =
            let
                when =
                    date ++ " " ++ tmpDef "eventTime" m.clock m

                name =
                    String.trim (tmp "event" m)

                raw =
                    pack (Dict.fromList [ ( "when", when ), ( "name", name ), ( "alarm", tmpDef "alarm" "1" r ) ])
            in
            if name == "" || date == "" then
                notify "dateError" r

            else
                saveData [ ( "agenda", packList (raw :: agenda) ), ( "seen." ++ raw, "" ) ] r |> put [ ( "event", "" ) ] |> notify "saved"

        show i raw =
            let
                event =
                    unpack raw
            in
            card
                [ line
                    [ button [ H.onClick (Run (put [ ( "day", String.left 10 (get "when" event) ) ])) ] [ text (get "when" event) ]
                    , strong [] [ text (get "name" event) ]
                    , if get "alarm" event == "1" then
                        labelText m "reminder"

                      else
                        blank
                    , act m "file.delete" (saveData [ ( "agenda", packList (without i agenda) ) ])
                    ]
                ]
    in
    pageBody ([ line [ dateInput "day" "date" date, act m "today" (put [ ( "day", dateOf m ) ]), strong [] [ text m.clock ] ], box "month" (List.map (\s -> strong [] [ text s ]) (String.words (t m "days")) ++ List.repeat gap (span [] []) ++ List.map day (List.range 1 days)), line [ entry m "event", dateInput "eventTime" "time" (tmpDef "eventTime" m.clock m), check m "reminder" (tmp "alarm" m /= "0") (\b -> put [ ( "alarm", flag b ) ]), act m "add" add ] ] ++ List.indexedMap show agenda)


mediaView m =
    let
        playing =
            tmp "playing" m == "1"

        track =
            tmpDef "track" "rain" m

        play k =
            put [ ( "track", k ), ( "progress", "0" ), ( "playing", "0" ) ]

        seek s =
            put [ ( "progress", s ), ( "seek", num (1 + int (tmp "seek" m)) ) ]
    in
    let
        tracks =
            List.map (\k -> pickButton (t m k) (track == k) (Run (play k))) [ "rain", "wind", "video" ]
    in
    if track == "video" then
        shell tracks [ p [] [ labelText m "selectVideo" ], Html.node "local-video" [ A.attribute "data-heading" "Rick Astley · Never Gonna Give You Up", A.attribute "data-label" (t m "fileVideo"), A.attribute "data-error" (t m "videoError") ] [] ]

    else
        shell tracks
            [ box "player" [ div [ A.classList [ ( "disc", True ), ( "spinning", playing ) ] ] [], h2 [] [ labelText m track ], labelText m "audioHint" ]
            , line
                [ act m
                    (if playing then
                        "pause"

                     else
                        "play"
                    )
                    (put [ ( "playing", flag (not playing) ) ])
                , text ("0:" ++ pad2 (int (tmp "progress" m)) ++ " / 1:00")
                ]
            , slider m "progressBar" 0 59 (tmpDef "progress" "0" m) seek
            , slider m "volume" 0 100 (opt "volume" "35" m) (\v -> config [ ( "volume", v ) ])
            , check m "mute" (setting "mute" m == "1") (\b -> config [ ( "mute", flag b ) ])
            ]


readerView m =
    let
        doc =
            docFields "reader" m

        content =
            get "body" doc

        query =
            String.toLower (tmp "readerFind" m)

        chunks s =
            if String.length s <= 240 then
                [ s ]

            else
                String.left 240 s :: chunks (String.dropLeft 240 s)

        pages =
            chunks content

        index =
            clamp 0 (List.length pages - 1) (int (tmp "page" m))

        jump n =
            put [ ( "page", num (clamp 0 (List.length pages - 1) n) ) ]

        search r =
            let
                ids =
                    List.indexedMap Tuple.pair pages |> List.filter (\( _, s ) -> String.contains query (String.toLower s)) |> List.map Tuple.first
            in
            case List.head (List.filter ((<) index) ids ++ ids) of
                Nothing ->
                    notify "none" r

                Just i ->
                    jump i r

        here =
            at index pages

        marked =
            if query == "" then
                [ text here ]

            else
                let
                    indices =
                        String.indexes query (String.toLower here)

                    len =
                        String.length query

                    piece a b =
                        [ mark [] [ text (String.slice a (a + len) here) ], text (String.slice (a + len) b here) ]
                in
                text (String.left (Maybe.withDefault (String.length here) (List.head indices)) here) :: List.concat (List.map2 piece indices (List.drop 1 indices ++ [ String.length here ]))
    in
    box "layout"
        [ bar [ cmd m "file.open" (Show (PickFor "reader")), act m "back" (jump (index - 1)), text (t m "page" ++ " " ++ num (index + 1) ++ " / " ++ num (List.length pages)), act m "next" (jump (index + 1)), field (t m "browser.search") (tmp "readerFind" m) (\v -> put [ ( "readerFind", v ) ]), act m "browser.search" search ]
        , box "workpage"
            [ div [ A.class "paperDoc", A.style "font-size" (tmpDef "zoom" "20" m ++ "px") ]
                (if content == "" then
                    [ labelText m "folderHint" ]

                 else
                    marked
                )
            ]
        , slider m "zoom" 12 48 (tmpDef "zoom" "20" m) (\v -> put [ ( "zoom", v ) ])
        ]


terminalView m =
    let
        fs =
            m.profile.files

        dir =
            case F.get (int (tmp "cwd" m)) fs of
                Just f ->
                    if f.body == Nothing then
                        f.id

                    else
                        0

                Nothing ->
                    0

        cwd =
            Console.path fs dir

        user =
            opt "profile" (t m "guest") m

        command =
            tmp "command" m

        history =
            unpackList (tmp "termHistory" m)

        posIndex =
            int (tmpDef "termIndex" "-1" m)

        env =
            { files = fs
            , tr = t m
            , user = user
            , clock = m.clock
            , date = dateOf m
            , history = history
            , read =
                \f ->
                    if compatible "reader" f then
                        Just (docText f)

                    else
                        Nothing
            }

        enter s =
            put [ ( "command", s ), ( "termIndex", "-1" ), ( "termMatches", "" ) ]

        run raw r =
            let
                clean =
                    String.trim raw

                answer =
                    Console.execute env dir clean

                previous =
                    tmp "log" m

                log =
                    if String.toLower clean == "clear" then
                        ""

                    else
                        String.right 24000
                            (previous
                                ++ cwd
                                ++ " $ "
                                ++ clean
                                ++ "\n"
                                ++ (if answer.output == "" then
                                        ""

                                    else
                                        (if answer.ok then
                                            ""

                                         else
                                            "! "
                                        )
                                            ++ answer.output
                                            ++ "\n"
                                   )
                            )

                changed =
                    case answer.created of
                        Just f ->
                            setFiles (f :: fs) r |> record Created

                        Nothing ->
                            r
            in
            if clean == "" then
                enter "" r

            else
                changed
                    |> enter ""
                    |> put [ ( "termHistory", packList (List.take 60 (clean :: history)) ), ( "cwd", num answer.dest ), ( "log", log ) ]
                    |> practiceIf "echo" (String.startsWith "echo " (String.toLower clean) && answer.output == "Salute!")

        browse n =
            let
                i =
                    clamp -1 (List.length history - 1) (posIndex + n)

                draft =
                    if posIndex == -1 then
                        command

                    else
                        tmp "termDraft" m
            in
            put
                [ ( "termIndex", num i )
                , ( "termDraft", draft )
                , ( "termMatches", "" )
                , ( "command"
                  , if i == -1 then
                        draft

                    else
                        at i history
                  )
                ]

        complete =
            case Console.complete fs dir command of
                [ s ] ->
                    enter
                        (s
                            ++ (if List.member s Console.commands then
                                    " "

                                else
                                    ""
                               )
                        )

                [] ->
                    put [ ( "termMatches", t m "none" ) ]

                xs ->
                    put [ ( "termMatches", String.join "   " xs ) ]

        keypress k ctrl shiftKey =
            case k of
                "ArrowUp" ->
                    ( Run (browse 1), True )

                "ArrowDown" ->
                    ( Run (browse -1), True )

                "Tab" ->
                    if shiftKey || command == "" then
                        ( Noop, False )

                    else
                        ( Run complete, True )

                "l" ->
                    if ctrl then
                        ( Run (put [ ( "log", "" ) ]), True )

                    else
                        ( Noop, False )

                _ ->
                    ( Noop, False )

        panel =
            tmp "termHelp" m == "1"

        helpRow k =
            button [ H.onClick (Run (enter (k ++ " "))), A.attribute "data-cmd" k ] [ code [] [ labelText m ("syntax." ++ k) ], span [] [ labelText m ("cli." ++ k) ] ]
    in
    box "layout console"
        [ bar [ btn m "cliHelp" (Run (put [ ( "termHelp", flag (not panel) ) ])) [ A.classList [ ( "chosen", panel ) ] ] [ text "? ", labelText m "cliHelp" ], act m "clear" (put [ ( "log", "" ) ]), strong [] [ text (user ++ " · " ++ cwd) ] ]
        , box "consoleBody"
            [ box "consoleScreen"
                [ div [ A.class "termOutput", A.id "termOutput" ]
                    [ strong [] [ text "Interlingue OS  /  Terminal" ], p [] [ labelText m "commandHelp" ], pre [] [ text (tmp "log" m) ] ]
                , if tmp "termMatches" m == "" then
                    blank

                  else
                    box "termMatches" [ text (tmp "termMatches" m) ]
                , Html.form [ A.class "prompt", H.onSubmit (Run (run command)) ]
                    [ strong [] [ text (cwd ++ " $") ], input [ A.id "termInput", A.spellcheck False, A.autocomplete False, A.attribute "aria-label" (t m "command"), A.value command, H.onInput (enter >> Run), H.preventDefaultOn "keydown" (D.map3 keypress (D.field "key" D.string) (D.field "ctrlKey" D.bool) (D.field "shiftKey" D.bool)) ] [], button [ A.type_ "submit", A.attribute "aria-label" (t m "go") ] [ text "↵" ] ]
                ]
            , if panel then
                box "cliHelp" ([ h3 [] [ labelText m "cliHelp" ], p [] [ labelText m "cliPick" ] ] ++ List.map helpRow Console.commands)

              else
                blank
            ]
        , box "status" [ labelText m "cliKeys" ]
        ]


paintView m =
    let
        doc =
            docFields "paint" m

        strokes =
            unpackList (get "strokes" doc)

        tool =
            tmpDef "brush" "pencil" m

        ink =
            tmpDef "paintColor" "#165ec7" m

        paper =
            tmpDef "paintPaper" "#ffffff" m

        size =
            tmpDef "thickness" "3" m

        opacity =
            tmpDef "paintOpacity" "100" m

        fill =
            tmp "paintFill" m == "1"

        zoom =
            tmpDef "paintZoom"
                (if m.w < 375 then
                    "30"

                 else if m.w < 445 then
                    "40"

                 else if m.w < 650 then
                    "50"

                 else if m.w < 890 then
                    "75"

                 else
                    "100"
                )
                m

        caption =
            tmp "paintText" m

        fontSize =
            tmpDef "paintSize" "24" m

        shape =
            List.member tool [ "circle", "rectangle", "triangle", "starShape" ]

        write raw redoList r =
            editDoc "paint" (Dict.insert "strokes" (packList raw) doc) r |> put [ ( "paintRedo", packList redoList ) ]

        redoStack =
            unpackList (tmp "paintRedo" m)

        undo =
            case strokes of
                [] ->
                    identity

                first :: rest ->
                    write rest (first :: redoStack)

        redo =
            case redoStack of
                [] ->
                    identity

                first :: rest ->
                    write (first :: strokes) rest

        append raw r =
            editDoc "paint" (Dict.singleton "strokes" (packList (raw :: unpackList (get "strokes" (docFields "paint" r))))) r |> put [ ( "paintRedo", "" ) ] |> paintPractice raw

        tools =
            String.words "pencil brushTip eraser bucket pipette textTool line arrowShape rectangle circle triangle starShape"

        choice k =
            btn m
                k
                (Run (put [ ( "brush", k ) ]))
                [ A.classList [ ( "chosen", tool == k ) ]
                , A.attribute "aria-pressed"
                    (if tool == k then
                        "true"

                     else
                        "false"
                    )
                ]
                [ img [ A.src ("paint.svg#" ++ k), A.alt "" ] [] ]

        group =
            box "toolGroup"

        iconBtn k glyph action disabled =
            btn m k action [ A.disabled disabled ] [ text glyph ]

        optionList name target current values suffix =
            select [ A.attribute "aria-label" (t m name), A.attribute "data-term" name, A.attribute "data-tip" (tip m name), H.onInput (\v -> Run (put [ ( target, v ) ])) ]
                (List.map (\v -> option [ A.value v, A.selected (v == current) ] [ text (v ++ suffix) ]) (String.words values))

        pick name target tone =
            input [ A.type_ "color", A.attribute "aria-label" (t m name), A.attribute "data-term" name, A.attribute "data-tip" (tip m name), A.value tone, H.onInput (\v -> Run (put [ ( target, v ) ])) ] []

        palette =
            String.words "171923 666974 8c362e dc3140 f27628 f6c928 57a834 078567 10aaca 165ec7 292a89 713ab3 c33083 8d5940 ffffff c8cbd1 e99e95 ff8391 ffbd7e ffec91 b6eb7a 7ce0bb 8ee3f5 92bafa b1abe8 d0a1f4 ffafe0 e0b589"

        swatch code =
            let
                tone =
                    "#" ++ code
            in
            button [ A.classList [ ( "inkNow", ink == tone ), ( "targetInk", tmp "taskId" m == "shapes" && List.member code [ "dc3140", "165ec7" ] ) ], A.attribute "data-term" "swatch", A.attribute "data-tip" (String.toUpper tone ++ "\n" ++ tip m "swatch"), A.attribute "aria-label" (t m "swatch" ++ " " ++ tone), A.style "background" tone, H.onClick (Run (put [ ( "paintColor", tone ) ])), H.preventDefaultOn "contextmenu" (D.succeed ( Run (put [ ( "paintPaper", tone ) ]), True )) ] []

        commands =
            box "wordTools"
                [ group [ iconBtn "new" "📄" (Run (guardDoc "paint" (loadDoc "paint" "" Dict.empty))) False, iconBtn "file.open" "📂" (Show (PickFor "paint")) False, iconBtn "file.save" "💾" (Run (saveDoc "paint")) False, iconBtn "file.save_as" "✎" (Show (SaveFor "paint")) False, iconBtn "png" "↓ PNG" Noop False ]
                , group [ iconBtn "edit.undo" "↶" (Run undo) (strokes == []), iconBtn "edit.redo" "↷" (Run redo) (redoStack == []), iconBtn "clear" "⌫" (Show (Ask "clearDrawing" (Run (append "clear")))) (strokes == []) ]
                , group
                    [ if tool == "textTool" then
                        optionList "fontSize" "paintSize" fontSize "12 16 20 24 32 48 64" " px"

                      else
                        optionList "strokeWidth" "thickness" size "1 2 3 4 5 6 8 10 12 16 24" " px"
                    , optionList "opacity" "paintOpacity" opacity "20 40 60 80 100" " %"
                    , btn m
                        "fillShape"
                        (Run (put [ ( "paintFill", flag (not fill) ) ]))
                        [ A.classList [ ( "chosen", shape && fill ) ], A.disabled (not shape) ]
                        [ text
                            (if fill && shape then
                                "■"

                             else
                                "□"
                            )
                        ]
                    ]
                , group
                    [ btn m "gridlines" (Run (put [ ( "paintGrid", flag (tmp "paintGrid" m /= "1") ) ])) [ A.classList [ ( "chosen", tmp "paintGrid" m == "1" ) ] ] [ text "▦" ]
                    , optionList "zoom" "paintZoom" zoom "30 40 50 75 100 125 150 200 300 400" " %"
                    ]
                ]

        surface =
            Html.node "ie-canvas"
                [ A.classList [ ( "canvas", True ), ( "paintGrid", tmp "paintGrid" m == "1" ) ], A.style "width" (px (7 * int zoom)), A.style "height" (px (340 * int zoom // 100)), A.attribute "data-strokes" (packList (visibleStrokes strokes)), A.attribute "data-tool" tool, A.attribute "data-ink" ink, A.attribute "data-paper" paper, A.attribute "data-size" size, A.attribute "data-opacity" opacity, A.attribute "data-fill" (flag (shape && fill)), A.attribute "data-caption" caption, A.attribute "data-font-size" fontSize, A.attribute "data-filename" (docName "paint" m), A.attribute "data-label" (t m "canvasArea"), stop "stroke" (D.map (append >> Run) (D.field "detail" D.string)), stop "pickink" (D.map (\v -> Run (put [ ( "paintColor", v ), ( "brush", "pencil" ) ])) (D.field "detail" D.string)) ]
                []

        keys ctrl shiftKey k targetClass =
            if ctrl && targetClass /= "caption" then
                case String.toLower k of
                    "z" ->
                        ( Run
                            (if shiftKey then
                                redo

                             else
                                undo
                            )
                        , True
                        )

                    "y" ->
                        ( Run redo, True )

                    _ ->
                        ( Noop, False )

            else
                ( Noop, False )
    in
    div [ A.class "layout artStudio", H.preventDefaultOn "keydown" (D.map4 keys (D.field "ctrlKey" D.bool) (D.field "shiftKey" D.bool) (D.field "key" D.string) (D.at [ "target", "className" ] D.string)) ]
        [ commands
        , if tool == "textTool" then
            box "paintCaption" [ labelText m "textTool", input [ A.class "caption", A.attribute "aria-label" (t m "textTool"), A.placeholder (t m "typeCaption"), A.maxlength 180, A.value caption, H.onInput (\v -> Run (put [ ( "paintText", v ) ])) ] [] ]

          else
            blank
        , box "paintBody" [ box "paintTools" [ strong [] [ labelText m "tools" ], box "paintButtons" (List.map choice tools) ], box "canvasWrap" [ surface ] ]
        , box "colorsBar" [ box "pots" [ pick "backgroundInk" "paintPaper" paper, pick "foreground" "paintColor" ink ], btn m "swapInk" (Run (put [ ( "paintColor", paper ), ( "paintPaper", ink ) ])) [] [ text "⇄" ], box "swatches" (List.map swatch palette), box "inkValue" [ strong [] [ text (String.toUpper ink) ], labelText m "palette" ] ]
        , box "status" [ strong [] [ labelText m tool ], span [ A.class "toolGuide" ] [ text (get ("tip." ++ tool) m.ui) ], span [ A.class "paintPoint" ] [], span [] [ text "700 × 340 px" ] ]
        ]


saveShortcut k =
    H.preventDefaultOn "keydown"
        (D.map3
            (\ctrl shift keyName ->
                if ctrl && String.toLower keyName == "s" && List.member k [ "writer", "sheet", "paint" ] then
                    ( if shift then
                        Show (SaveFor k)

                      else
                        Run (saveDoc k)
                    , True
                    )

                else
                    ( Noop, False )
            )
            (D.field "ctrlKey" D.bool)
            (D.field "shiftKey" D.bool)
            (D.field "key" D.string)
        )


captureNotes event =
    H.on event (D.map2 (\a b -> Run (put [ ( "na", num a ), ( "nb", num b ) ])) (D.at [ "target", "selectionStart" ] D.int) (D.at [ "target", "selectionEnd" ] D.int))


notesClipboard op m =
    let
        a =
            int (tmp "na" m)

        b =
            int (tmp "nb" m)

        insert value =
            change (Edit (String.left a m.body ++ value ++ String.dropLeft b m.body)) m |> put [ ( "na", num (a + String.length value) ), ( "nb", num (a + String.length value) ) ]
    in
    if op == "paste" then
        insert (tmp "clipboard" m)

    else if a == b then
        notify "bad" m

    else
        put [ ( "clipboard", String.slice a b m.body ) ]
            (if op == "cut" then
                insert ""

             else
                m
            )
            |> notify "edit.copy"



-- Ludes


discover id m =
    record (Discovered id) m


lookupGame k m =
    launch Lex (change (Choose ("desktop." ++ k)) (put [ ( "domain", "" ), ( "filter", "" ) ] { m | query = t m k }))


mineAction action m =
    let
        g =
            Mines.update action m.mines

        r =
            { m | mines = g } |> whenStep (m.mines.phase == Mines.Ready && g.phase /= Mines.Ready) "play"

        bestKey =
            "mines.best." ++ g.level

        best =
            setting bestKey m
    in
    if g.phase == Mines.Won && m.mines.phase /= Mines.Won then
        let
            win =
                record (MineWin g.level g.seconds) (saveData [ ( "mines.last." ++ g.level, num g.seconds ) ] r)
        in
        if best == "" || g.seconds < int best then
            record (MineRecord g.level g.seconds) (saveData [ ( bestKey, num g.seconds ) ] win)

        else
            win

    else
        r


snakeAction action m =
    let
        g =
            Snake.update action m.snake

        r =
            { m | snake = g } |> whenStep (g.phase == Snake.Moving && g.body /= m.snake.body) "play"

        scored =
            if g.score > m.snake.score || g.phase == Snake.Over && m.snake.phase /= Snake.Over then
                saveData [ ( "snake.score", num g.score ) ] r

            else
                r
    in
    if g.score > int (setting "snake.best" m) then
        record (SnakeRecord g.score) (saveData [ ( "snake.best", num g.score ) ] scored)

    else
        scored


chessAction action m =
    let
        next =
            Chess.update action m.chess

        updated =
            { m | chess = next }

        saved =
            if next.history == m.chess.history && next.human == m.chess.human && next.hard == m.chess.hard then
                updated

            else
                saveData [ ( "chess.board", Chess.encode next ) ] updated
                    |> (if next.result == "mate" && next.pos.turn /= next.human then
                            saveData [ ( "chessWon", "1" ) ]

                        else
                            identity
                       )
                    |> practiceIf "knight"
                        (case next.history of
                            ( previousPos, ( i, _, _ ) ) :: _ ->
                                List.length next.history > List.length m.chess.history && Chess.get previousPos i == 2 * next.human

                            _ ->
                                False
                        )
    in
    case action of
        Chess.Click i ->
            let
                v =
                    Chess.get m.chess.pos i

                term =
                    Chess.piece v
            in
            if v == 0 then
                saved

            else
                record (PieceViewed term) (discover ("desktop." ++ term) saved)

        _ ->
            saved


gameView k m =
    let
        tr =
            t m

        chess =
            m.chess.inspected

        selected =
            m.cards.selected

        piece =
            Chess.piece chess

        rank =
            Study.rank selected

        suit =
            Study.suit selected

        translate lang keyName =
            List.filter (\e -> Lexicon.key e == keyName) m.terms |> List.head |> Maybe.map lang |> Maybe.withDefault ""

        name lang join =
            translate lang rank ++ join ++ String.toLower (translate lang suit)

        cardName =
            tr rank ++ tr "cardOf" ++ String.toLower (tr suit)

        link termKey =
            act m termKey (lookupGame termKey)

        lesson symbol title french english description keys =
            box "lesson"
                [ span [ A.class "badge" ] [ labelText m "provisional" ]
                , div [ A.class "studySymbol" ] [ text symbol ]
                , h2 [] [ text title ]
                , if aid m == "aid1" then
                    div [] [ p [ A.lang "fr" ] [ text ("FR · " ++ french) ], p [ A.lang "en" ] [ text ("EN · " ++ english) ] ]

                  else
                    blank
                , p [] [ text description ]
                , strong [] [ labelText m "lex" ]
                , line (List.map link keys)
                ]

        sendChess action =
            Run (chessAction action)

        restart c =
            let
                msg =
                    sendChess (Chess.Restart c)
            in
            if Chess.canUndo m.chess && m.chess.result == "" then
                Show (Ask "restartChess" msg)

            else
                msg

        cardAction action r =
            let
                next =
                    Free.update action r.cards

                updated =
                    { r | cards = next }

                saved =
                    if next.board == r.cards.board then
                        updated

                    else
                        saveData [ ( "free.board", Free.encode next ) ] updated

                inspectCard i =
                    record (CardViewed i) (discover ("desktop." ++ Study.rank i) (discover ("desktop." ++ Study.suit i) saved))
            in
            case action of
                Free.Click i depth ->
                    if depth > 0 then
                        List.drop (depth - 1) (Free.pile i r.cards.board) |> List.head |> Maybe.map inspectCard |> Maybe.withDefault saved

                    else
                        saved

                _ ->
                    saved

        sendCard action =
            Run (cardAction action)

        dealButton label question action =
            let
                msg =
                    sendCard action
            in
            cmd m
                label
                (if List.isEmpty m.cards.history || Free.score m.cards.board == 52 then
                    msg

                 else
                    Show (Ask question msg)
                )

        layout commands words contents status =
            box "layout"
                [ bar
                    (commands
                        ++ [ Keyed.node "span"
                                []
                                [ ( if front m == Just (Extra k) then
                                        "active"

                                    else
                                        "idle"
                                  , select [ A.attribute "aria-label" (tr "vocabulary"), H.onInput (\v -> Run (lookupGame v)) ]
                                        (option [ A.value "", A.selected True, A.disabled True ] [ labelText m "vocabulary" ]
                                            :: List.map
                                                (\v ->
                                                    option [ A.value v, A.selected False ]
                                                        [ text
                                                            (tr v
                                                                ++ (if v == "checkChess" then
                                                                        " +"

                                                                    else
                                                                        ""
                                                                   )
                                                            )
                                                        ]
                                                )
                                                words
                                        )
                                  )
                                ]
                           , cmd m "rulesGame" (Show (Instructions k))
                           , helpButton m
                           ]
                    )
                , box "playArea" contents
                , box "status" [ text status ]
                ]
    in
    case k of
        "chess" ->
            layout
                [ cmd m "newGame" (restart m.chess.human)
                , cmd m
                    (if m.chess.human == 1 then
                        "playBlack"

                     else
                        "playWhite"
                    )
                    (restart -m.chess.human)
                , btn m
                    "difficulty"
                    (sendChess Chess.Level)
                    []
                    [ labelText m
                        (if m.chess.hard then
                            "intermediate"

                         else
                            "beginner"
                        )
                    ]
                , btn m "edit.undo" (sendChess Chess.Undo) [ A.disabled (not (Chess.canUndo m.chess)) ] [ labelText m "edit.undo" ]
                , btn m "hintGame" (sendChess Chess.Suggest) [ A.disabled (Chess.thinking m.chess || m.chess.result /= "") ] [ labelText m "freeHint" ]
                ]
                (String.words "chess boardChess piece king queen rook bishop knight pawn whites blacks square rankChess column diagonal capture checkChess mate castle promotion drawChess moveChess opponent chessEngine moveLog legalMoves")
                [ Chess.view tr sendChess m.chess, box "chessSide" [ Chess.panel tr sendChess m.chess, lesson (Chess.glyph chess) (tr piece) (translate .fr piece) (translate .en piece) (tr (piece ++ "Info")) [ piece, Chess.side chess ] ] ]
                (tr "player" ++ " · " ++ tr (Chess.side m.chess.human) ++ "    |    " ++ tr "opponent" ++ " · " ++ tr (Chess.side -m.chess.human) ++ "    |    " ++ tr "freeMoves" ++ " · " ++ num (List.length m.chess.history))

        "freecell" ->
            layout
                [ dealButton "shuffle" "newDeal" Free.Shuffle
                , dealButton "freeRestart" "freeAgain" Free.Restart
                , btn m "edit.undo" (sendCard Free.Undo) [ A.disabled (List.isEmpty m.cards.history) ] [ labelText m "edit.undo" ]
                , btn m "freeHint" (sendCard Free.Hint) [ A.disabled (Free.score m.cards.board == 52) ] [ labelText m "freeHint" ]
                , if Free.canFinish m.cards.board then
                    cmd m "finishGame" (sendCard Free.Finish)

                  else
                    blank
                ]
                (String.words "freecell playingCard deck" ++ Study.ranks ++ Study.suits ++ String.words "suit redCard blackCard column pile freeSlot foundation deal shuffle")
                [ Free.view tr sendCard m.cards, lesson (Study.symbol selected) cardName (name .fr " de ") (name .en " of ") (tr (Study.colour selected)) [ rank, suit, Study.colour selected ] ]
                (tr "freeMoves" ++ " · " ++ num (List.length m.cards.history) ++ "    |    " ++ tr m.cards.notice)

        "mines" ->
            let
                g =
                    m.mines

                mode =
                    case g.phase of
                        Mines.Ready ->
                            "gameReady"

                        Mines.Playing ->
                            "gameActive"

                        Mines.Won ->
                            "victory"

                        Mines.Lost _ ->
                            "defeat"

                new level =
                    Run (mineAction (Mines.New level))

                levelButton v =
                    btn m v (new v) [ A.classList [ ( "chosen", g.level == v ) ] ] [ labelText m v ]

                times label prefix =
                    strong [ A.title (hint m label) ] [ text (tr label ++ " · " ++ opt (prefix ++ g.level) "—" m ++ " s") ]
            in
            layout ([ cmd m "newGame" (new g.level) ] ++ List.map levelButton [ "beginner", "intermediate", "expert" ] ++ [ btn m "flagMine" (Run (mineAction Mines.Toggle)) [ A.classList [ ( "chosen", g.marking ) ] ] [ text ("⚑ " ++ tr "flagMine") ] ])
                (String.words "mines mine square flagMine reveal timer bestTime beginner intermediate expert victory defeat newGame")
                [ box "mineWrap" [ mineBoard m mode, line [ times "bestTime" "mines.best.", times "previousScore" "mines.last." ] ] ]
                (tr mode ++ " · " ++ tr "mineTip")

        _ ->
            let
                g =
                    m.snake

                mode =
                    case g.phase of
                        Snake.Ready ->
                            "startGame"

                        Snake.Moving ->
                            "pause"

                        Snake.Paused ->
                            "resumeGame"

                        Snake.Over ->
                            "defeat"

                        Snake.Full ->
                            "victory"

                turn ( dir, symbol ) =
                    button [ H.onClick (Run (snakeAction (Snake.Turn dir))), A.class dir ] [ text symbol ]

                score keyName value =
                    div [ A.title (hint m keyName) ] [ labelText m keyName, strong [] [ text (num value) ] ]
            in
            layout [ act m "newGame" (snakeAction Snake.New), btn m mode (Run (snakeAction Snake.Toggle)) [ A.disabled (List.member g.phase [ Snake.Over, Snake.Full ]) ] [ labelText m mode ] ]
                (String.words "snake food headSnake tail wall collision score best pause resumeGame startGame newGame victory defeat")
                [ snakeBoard g
                , box "snakePanel"
                    [ score "score" g.score
                    , score "best" (int (setting "snake.best" m))
                    , box "pad" (List.map turn [ ( "ArrowUp", "↑" ), ( "ArrowLeft", "←" ), ( "ArrowDown", "↓" ), ( "ArrowRight", "→" ) ])
                    , strong []
                        [ labelText m
                            (if g.phase == Snake.Moving then
                                "gameActive"

                             else if g.phase == Snake.Paused then
                                "pause"

                             else
                                mode
                            )
                        ]
                    ]
                ]
                (tr "arrowsGame"
                    ++ " · "
                    ++ tr "food"
                    ++ " +1"
                    ++ (if g.phase == Snake.Ready then
                            "   |   " ++ tr "previousScore" ++ " · " ++ opt "snake.score" "—" m

                        else
                            ""
                       )
                )


mineBoard m mode =
    let
        g =
            m.mines

        lost =
            case g.phase of
                Mines.Lost _ ->
                    True

                _ ->
                    False

        counterLed k n =
            span [ A.title (hint m k) ] [ text (String.padLeft 3 '0' (num n)) ]

        tile i =
            let
                seen =
                    Set.member i g.seen

                marked =
                    Set.member i g.flags

                bomb =
                    Set.member i g.bombs

                n =
                    if seen then
                        Mines.count g i

                    else
                        0

                glyph =
                    if lost && bomb then
                        "✹"

                    else if lost && marked then
                        "×"

                    else if marked then
                        "⚑"

                    else if n > 0 then
                        num n

                    else
                        ""

                label =
                    if marked || g.marking then
                        "flagMine"

                    else if lost && bomb then
                        "mine"

                    else
                        "reveal"
            in
            button [ A.classList [ ( "tile", True ), ( "seen", seen || lost && bomb ), ( "boom", g.phase == Mines.Lost i ), ( "marked", marked ), ( "n" ++ num n, True ) ], A.title (hint m label), A.attribute "aria-label" (t m label ++ " " ++ num (i + 1) ++ " " ++ glyph), H.onClick (Uncover i), H.custom "contextmenu" (D.succeed { message = Run (mineAction (Mines.Mark i)), stopPropagation = True, preventDefault = True }) ] [ text glyph ]
    in
    box "mineCase"
        [ box "counters"
            [ counterLed "mine" (g.total - Set.size g.flags)
            , btn m
                "newGame"
                (Run (mineAction (Mines.New g.level)))
                []
                [ text
                    (if lost then
                        "☹"

                     else if mode == "victory" then
                        "★"

                     else
                        "☺"
                    )
                ]
            , counterLed "timer" g.seconds
            ]
        , div
            [ A.class ("mineGrid " ++ g.level)
            , A.style "grid-template-columns" ("repeat(" ++ num g.w ++ ",var(--tile))")
            ]
            (List.map tile (Mines.cells g))
        ]


snakeBoard g =
    let
        block cls i =
            div [ A.class cls, A.style "grid-column" (num (1 + modBy Snake.size i)), A.style "grid-row" (num (1 + i // Snake.size)) ] []

        segment n i =
            block
                (if n == 0 then
                    "serpentHead"

                 else
                    "segment"
                )
                i
    in
    box "snakeGrid"
        ((if g.food >= 0 then
            [ block "fruit" g.food ]

          else
            []
         )
            ++ List.indexedMap segment g.body
        )
