# Echo Roads · Android preview

The main branch runs `bash ci/preview.sh` on GitHub Actions. It imports Godot, renders gameplay with software graphics and runs the headless driving checks. Open the Gameplay artifact for screenshots and logs. Android exports stay manual until the owner approves the visuals.

## How to drive

Hold the tall pedal and steer with the arrows. The short pedal brakes, then reverses. Enter a corner, press Drift and steer, then straighten the car as you release Drift. Use N₂O on a straight. The map opens free drive, four jobs and the offline daily drive. Pause to switch cars, adjust settings or rewind once. Switching cars during a mission restarts it.

On desktop, use WASD or the arrow keys, Space for drift, Shift for boost, C for camera, R for reset, M for map and P for pause.

## Store listing draft

**Echo Roads**

Drive the coast, dodge the tide and team up with your own replay.

Race through the old bazaar with a tray of chai, guide a van past a flooded road and turn your last drive into a getaway plan. On the first pass, lead the patrol away. On the second, stay close to your blue Echo while you make the delivery.

Choose a hatchback, rally car or sports car. Find shortcuts, chase your best time and try a different route each day. Play offline.

## Privacy notice draft

Echo Roads stores your cars, settings, game progress, best times and driving replays on the device. Replays contain virtual vehicle movement. Tilt steering reads the phone’s gravity sensor while you drive. The offline daily route uses the device date. The game has no account, ads or analytics. The benchmark displays the device model and performance locally. The Copy button puts that report on your clipboard. Clearing app data removes your local progress.

Before publication add the publisher’s name, contact details and effective date. Confirm backup and permission behaviour against the signed package.

## Phone acceptance after approval

1. Check installation, cold start and how the controls fit around cutouts.
2. Try each car, camera, brakes, drift, jump, boost and tilt.
3. Finish all four missions and look for skipped gates, stuck traffic or impossible turns.
4. Try a replay, reset and rewind. Check that your Echo follows its recorded path.
5. Verify a saved result and settings after backgrounding, restarting and updating with the same signing identity.
6. Drive a complete weather cycle and take the left fork at high tide.
7. Run the 60-second benchmark on Low, then repeat after 15 minutes. Check device memory, heat, frame times and draw calls separately.
8. Review final permissions, notices, signing, build sizes, native library alignment and platform requirements before publishing.

## Remaining work

This preview uses a constrained circuit with four branches, scripted traffic and a simplified tyre model. Phone performance, audio balance, native controls, release signing and store acceptance are unverified. The map uses prebuilt geometry and distance culling. Threaded streaming, a full vehicle damage simulation and adaptive music are absent.
