# Regional buildings, batches 134–153

Run `bash verify.sh 134` for one pack, pass several numeric pack IDs for a subset, or omit arguments for all twenty. The script creates a fresh temporary directory and prints its path. It needs Blender 4.3.2, Godot 4.8, Bash, GNU timeout and Python with NumPy and Pillow. Review the contact, distance and condition sheets before publishing. The script never updates the catalog or GitHub.

Each pack contains ten independently placeable building profiles. Choose one named mesh per instance, such as `BLD-001331_R0`. The six alternatives are R0, R1, R2, frame, damaged and ruined. The Blender gallery contains ten additional MASTER meshes. The GLB is a resource collection with overlapping alternatives at the origin. Its root is unsuitable as a placed scene.

The ground datum is zero, with no surrounding terrain, trees or water. For raft models this datum represents the pontoon underside. Determine waterline, hillside fit, anchoring, access, collisions and navigation during integration. Supports and weather-related features are static exterior art. No device benchmark or gameplay behavior is implied.

The three distance budgets are 2,500, 800 and 250 triangles per building. The manifest records measured counts, materials, bounds and geometry hashes. The Blender renderer arranges copies only in memory, scaling the preview grid to fit projected bounds while leaving saved assets at authored scale. The map atlas contains 128-pixel transparent tiles. Read the pixel rectangles from the manifest.
