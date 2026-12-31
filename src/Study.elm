module Study exposing (..)

import Data exposing (at)


ranks =
    String.words "ace two three four five six seven eight nine ten jack cardQueen cardKing"


suits =
    String.words "hearts spades diamonds clubs"


rank id =
    at (modBy 13 id) ranks


suit id =
    at (id // 13) suits


symbol id =
    at (id // 13) (String.words "♥ ♠ ♦ ♣")


colour id =
    if modBy 2 (id // 13) == 0 then
        "redCard"

    else
        "blackCard"
