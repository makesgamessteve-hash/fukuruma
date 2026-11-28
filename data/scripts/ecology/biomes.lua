-- What lives where (ecology spec): per world class, the body plans its creatures are drawn from. Each role (grazer,
-- predator) gives a size range (metres), leg counts to choose from, a palette (colours to blend between) and ranges of
-- neck and tail. Worlds of a class not listed use "terran". Data: mods may add or change classes.
return {
  terran = {
    grazer = { size = { 1.2, 3.2 }, legs = { 2, 4, 4, 6 }, palette = { { 0.45, 0.38, 0.25 }, { 0.6, 0.55, 0.4 }, { 0.35, 0.45, 0.3 } }, neck = { 0, 0.6 }, tail = { 0, 0.8 } },
    predator = { size = { 1.5, 4 }, legs = { 2, 4, 4, 6 }, palette = { { 0.3, 0.3, 0.45 }, { 0.5, 0.25, 0.2 }, { 0.25, 0.3, 0.25 } }, neck = { 0, 0.5 }, tail = { 0.2, 0.8 } },
  },
  ocean = { -- shore walkers: low, many-legged, sea colours
    grazer = { size = { 1, 2.5 }, legs = { 6, 6, 4 }, palette = { { 0.2, 0.45, 0.5 }, { 0.3, 0.6, 0.55 }, { 0.55, 0.65, 0.6 } }, neck = { 0, 0.2 }, tail = { 0.4, 1 } },
    predator = { size = { 2, 4.5 }, legs = { 6, 4 }, palette = { { 0.15, 0.25, 0.4 }, { 0.2, 0.35, 0.35 } }, neck = { 0, 0.3 }, tail = { 0.5, 1 } },
  },
  desert = { -- long-legged and pale, the colours of sand and rock
    grazer = { size = { 1.5, 3.5 }, legs = { 4, 4, 2 }, palette = { { 0.75, 0.62, 0.42 }, { 0.62, 0.5, 0.35 } }, neck = { 0.4, 0.9 }, tail = { 0, 0.4 } },
    predator = { size = { 1.2, 3 }, legs = { 6, 4 }, palette = { { 0.55, 0.38, 0.22 }, { 0.7, 0.55, 0.35 } }, neck = { 0, 0.3 }, tail = { 0.6, 1 } },
  },
  ice = { -- heavy and short-necked, pale fur
    grazer = { size = { 2, 4 }, legs = { 4 }, palette = { { 0.85, 0.85, 0.82 }, { 0.7, 0.72, 0.75 } }, neck = { 0, 0.2 }, tail = { 0, 0.3 } },
    predator = { size = { 2, 4.5 }, legs = { 4, 2 }, palette = { { 0.9, 0.92, 0.95 }, { 0.55, 0.58, 0.62 } }, neck = { 0, 0.3 }, tail = { 0, 0.5 } },
  },
  super_earth = { -- heavy gravity: low and broad, many legs
    grazer = { size = { 1, 2.4 }, legs = { 6, 6, 4 }, palette = { { 0.4, 0.42, 0.3 }, { 0.5, 0.45, 0.35 } }, neck = { 0, 0.2 }, tail = { 0, 0.5 } },
    predator = { size = { 1.5, 3 }, legs = { 6 }, palette = { { 0.3, 0.25, 0.3 }, { 0.4, 0.3, 0.25 } }, neck = { 0, 0.2 }, tail = { 0.3, 0.7 } },
  },
}
