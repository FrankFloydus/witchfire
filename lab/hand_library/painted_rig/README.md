# Painted pose library

[Blender scene](hand.blend) · [Manifest and ImageGen prompts](poses.json) · [Atelier timelines](../README.md)

`painted-rig-v1` contains 15 transparent left-hand paintings at 1254 × 1254. Each entry in the manifest pairs a painting with its gray pose guide, prompt and SHA-256 digests. The [Idle master](../masters/rest_left.png) supplies the brushwork, skin, plum nails and mint edge. The guide sets the crop, silhouette, negative space and overlap. Preserve the margins even when a finger ends far from the edge.

## Inspect a pose

Open the project copy in Blender 4.2.1 LTS. Select the orthographic camera `HC | Camera pose` and scrub the Action `HC | 15 pose | Mano L`. The weighted mesh follows 21 bones. The frame numbers identify poses. Use the [Godot tracks](../README.md) for cast timing.

| Blender frame | Painting | Gray guide |
| --- | --- | --- |
| 1 | [Idle](01_Idle_L.png) | [Guide](guides/01_Idle_L.png) |
| 2 | [Clasp](02_Clasp_L.png) | [Guide](guides/02_Clasp_L.png) |
| 3 | [Channel](03_Channel_L.png) | [Guide](guides/03_Channel_L.png) |
| 4 | [Push](04_Push_L.png) | [Guide](guides/04_Push_L.png) |
| 5 | [Grasp Reach](05_Grasp_Reach_L.png) | [Guide](guides/05_Grasp_Reach_L.png) |
| 6 | [Grasp Curl](06_Grasp_Curl_L.png) | [Guide](guides/06_Grasp_Curl_L.png) |
| 7 | [Grasp Squeeze](07_Grasp_Squeeze_L.png) | [Guide](guides/07_Grasp_Squeeze_L.png) |
| 8 | [Grasp Crush](08_Grasp_Crush_L.png) | [Guide](guides/08_Grasp_Crush_L.png) |
| 9 | [Turn Edge](09_Turn_Edge_L.png) | [Guide](guides/09_Turn_Edge_L.png) |
| 10 | [Turn Palm](10_Turn_Palm_L.png) | [Guide](guides/10_Turn_Palm_L.png) |
| 11 | [Palm Closing](11_Palm_Closing_L.png) | [Guide](guides/11_Palm_Closing_L.png) |
| 12 | [Palm Closed](12_Palm_Closed_L.png) | [Guide](guides/12_Palm_Closed_L.png) |
| 13 | [Snap Press](13_Snap_Press_L.png) | [Guide](guides/13_Snap_Press_L.png) |
| 14 | [Snap Strike](14_Snap_Strike_L.png) | [Guide](guides/14_Snap_Strike_L.png) |
| 15 | [Ward Seal](15_Ward_Seal_L.png) | [Guide](guides/15_Ward_Seal_L.png) |
| 16 | Originale | Reference pose only |

## Tri Push study

Retired after gameplay review. Keep [the Blender pose](tri_push/TriPushTilt.blend) and [the painting](tri_push/TriPush_L.png) here for reference only. The runtime, game exporter and F6 shortcuts exclude this pose.

[TriPushForward.blend](tri_push/TriPushForward.blend) is the approved base pose for this adjustment. Its independent Actions let the thumb tips pass at different depths.

The earlier [TriPush.blend](tri_push/TriPush.blend) preserves the cupped finger reference in scene `Tri Push | Sphere study` at frame 1. Its thumbs were too high. Edit `Tri Push | Cup around ball` on the left rig. The right hand mirrors the collection. Hide `Tri Push | Fitting sphere` with its Outliner eye to check the silhouette. Use A for dorsal contact, B and C for finger depth and D for the +14 degree view. Keep the 15-pose master and its manifest unchanged.

## Check the project copy

From the repository root, with Blender on the path, run the [read-only check](../../../tools/hand_axes/check_blender.py).

```sh
blender --background --factory-startup --disable-autoexec lab/hand_library/painted_rig/hand.blend --python-exit-code 1 --python tools/hand_axes/check_blender.py
```

The check verifies the master, paintings, guides, marker order, armature, vertex group count, Action and camera. It evaluates 15 distinct posed meshes and prints a geometry and camera digest. Confirm the final report shows `External resources 0`. Keep the scene, guides and paintings together in local Git. The directory's `.gdignore` keeps these authoring files out of Godot's importer.

## Use the paintings

The [packager](../../../tools/hand_axes/atelier.mjs) validates the PNGs and embeds each left source once. [Orientation](../../../tools/hand_axes/pose-source.js) reflects the right hand and shifts its mint light to violet before contours, finger motion and equipment. A change to one source affects both hands. Check both wrist registrations in [painting.js](../../../tools/hand_axes/painting.js), the [gear anchors](../../../tools/hand_axes/pose-fits.json) and every clip using that drawing. Follow the [Atelier build](../../../tools/hand_axes/README.md#build) and refresh the [playable export](../../../docs/hand-atelier.md#editing).
