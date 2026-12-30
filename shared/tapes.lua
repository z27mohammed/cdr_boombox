-- The built-in tapes. `length`: seconds from one song to the next, the same as in web/js/tapes.js (a test compares them).
-- A song is never sent: the server keeps the number it is made from and when the tape began, every player's page works out the rest.
Tapes = {
    porch = { name = 'Porch Light', length = 128 },
    corner = { name = 'Corner Store', length = 116 },
    patio = { name = 'Patio Rumba', length = 104 },
    rain = { name = 'Rain on Tin', length = 124 },
    snow = { name = 'Snowed In', length = 100 },
    harbour = { name = 'Harbour Dub', length = 92 },
    drive = { name = 'Night Drive', length = 124 },
    block = { name = 'Block Party', length = 100 },
}
