# Film mode: restyling a rendered ride with AI (Chase Creek test)

The game renders the real ride: lidar terrain, the real track, its real curves and grades. An AI video tool then repaints those frames to look like film. The ground stays where it really is; the AI only changes how it looks. The game plays the result back by train position.

## What you get from me

- `chase_creek_test_raw.mp4`: about 2 minutes of the Baby Gauge ride, from 500 m to about 1,040 m up Chase Creek, at 10 mph, 24 fps, 1280×720. Rendered by the game.
- `clips/clip_01.mp4` … `clip_12.mp4`: the same ride cut into 11-second pieces that overlap by 1 second (clip 2 starts 10 seconds in, and so on). The overlap lets the game blend each seam, so a change of light between clips fades instead of jumping. Gemini Omni takes clips of up to 15 seconds.
- `reference/`: three period photos from the Library of Congress (public domain), to show the AI the place and the time.

## Which tool feature to use

Use the tool's **video-to-video** feature, sometimes called "restyle", "modify video" or "video transform". **Don't** use text-to-video or image-to-video: those invent their own camera path, and then the film no longer matches the track.

Several services offer this, for example Runway and Luma. Features and clip limits change often, so check what each one currently offers.

Settings, where the tool has them:
- **Keep structure / motion as high as it goes.** The camera path and the shapes of the hills must stay the same.
- **Same prompt, same style reference, same seed for every clip,** so the clips match.
- **Output at 24 fps, same length as the input.** If a tool changes the length, tell me.
- **Resolution 720p or higher.** The first Gemini test came back at 640×360, which looks soft full-screen; pick 720p or 1080p if the tool offers it.

## Prompt (copy for every clip)

> Restyle as a photograph-like film of the 1890s, shot from the cab of a small steam locomotive on a 20-inch-gauge mining railroad in a narrow desert canyon in eastern Arizona (Chase Creek, near Clifton). Keep the camera motion, the track, the canyon walls and every hill exactly where they are. Natural midday light, dusty air. Hillsides of tan and reddish rock and gravel with scattered low desert shrubs. The track is narrow, on wooden ties and gravel. Soft, slightly faded colors like an old hand-tinted photograph. No people.

**Things the AI must not add.** If the tool has a "negative prompt" box, use this list:

> saguaro cactus, tall cactus, red sandstone mesas, buttes, Monument Valley or Sedona scenery, pine forest, grass lawns, paved roads, cars, power lines, modern buildings, signs or text, people, animals, a second track, a different camera angle

Saguaros don't grow around Clifton, and the canyon is steep gravel and rock, not tall red cliffs. The mockup you showed got both of these wrong.

**Style reference image,** if the tool takes one: `reference/chase_creek_1903.jpg`. It's a real 1903 photo looking up Chase Creek, the same canyon.

## What to send back

The restyled clips, renamed to match (`clip_01.mp4` … `clip_12.mp4`). I'll check that each still lines up with the track, join them with `tools/join_restyled_clips.py` (which blends the overlaps), and load the result into film mode with `tools/import_ride_video.py`.

**First result (December 2026):** Gemini Omni restyled clip 1 well. The layout matched, the don't-add list held, it kept the clip's length and frame rate, and Steven judged the speed the same as the original. It came back at 640×360.

## Things to know

- **Labeling:** the result is an artistic reconstruction, not a historical record. The game will say so on screen when film mode is on.
- **Engine details:** the engine in the picture is our generic placeholder. The AI may change its details; that's fine for this test.
- **Seams:** clips may not match perfectly where one ends and the next begins. This test is partly to find out how bad that is.
- **The game:** it already plays the plain rendered version (no AI), so you can feel how film mode drives before the restyle comes back.
