# Musician

Sit down and play somethin, anywhere ya want. Pick a scenario, hit Play, it counts ya down 3-2-1 and you're jammin.

A Lua script for the **b0rk3d** RDR2 Online mod menu.

![Musician menu in b0rk3d](images/musician_menu.png)

## Why it exists

Thing is, RDR2's sittin-instrument scenarios figure there's a seat under ya. No seat, you're sittin on air like a dope. So this spawns one first - a chair or bench, or a stool for the pianos - and THEN starts the scenario. Pianos get a piano too.

## What ya can play

- **Chair:** Guitar, Blues Guitar, Banjo (plus Downbeat and Upbeat)
- **Bench:** Harmonica, Concertina, Jaw Harp (each with Downbeat and Upbeat), Mandolin, Fiddle
- **Piano:** Piano, Riverboat, Sketchy, Upperclass

## The menu

- **Seat height / Piano seat gap** - gettin the guy to actually land ON the seat was the whole fight. These are sliders on purpose, every seat sits a hair different and I'd rather you dial it in than me guessin. Raise or lower until you sit right, then press Play again.
- **Magician smoke when the props appear** - a puff of purple magician smoke pops on the seat, piano and fire as they show up, so they look conjured instead of just appearin.
- **Campfire** - drops a fire out front of ya. Pick the campfire type and the flame (Large, Bonfire, Small, Smolder or None for a cold fire), then set flame scale, how far out it sits and how far left or right. Campfire settings kick in the next time ya press Play.
- **Play / Stop** - Stop cleans up the seat, the piano and the fire. Stop also triggers on the controller Y button.

## Who sees what

The seat, piano and fire are networked props, and the flame and the magician smoke are networked particle effects, so the whole session sees ya playin. The whoosh with the smoke is a frontend sound though, so only you hear that one.

## Install

1. Drop `Musician.lua` into b0rk3d's `scripts` folder.
2. Load it from the LUA Loader tab. It shows up as **Musician**.

Works with b0rk3d 2.8 and V3.

## Saved settings

On b0rk3d builds with the storage library, your picks are kept in `scripts/config/Musician_saves.json` and come back every time the script loads - scenario, seat height and gap, magician smoke, and all the campfire stuff. Only settings get saved, never whether you're mid-song. **Reset settings to defaults** puts it all back (the sliders catch up after a reload).

On an older build without storage it just starts from the defaults every time.

## Credit

MIT licensed. If ya use it or build on it, please credit **GrymRpr / b0rk3d**.

- b0rk3d: https://github.com/GrymRpr/b0rk3d-V2
- YouTube: https://www.youtube.com/@Grym-b0rk3d
