extends Node

# World
const CHUNK_SIZE := Vector3i(16, 64, 16)
const BLOCK_SIZE := 1.0
const RENDER_DISTANCE := 6

# Player
const MOUSE_SENSITIVITY := 0.002
const PLAYER_SPEED := 5.0
const JUMP_VELOCITY := 8.0
const GRAVITY := 24.0
const PLAYER_HEIGHT := 1.8
const PLAYER_REACH := 6.0

# Threading
const THREAD_COUNT := 2
const CHUNKS_PER_FRAME_APPLY := 4
const BORDER_REBUILDS_PER_FRAME := 2

# Day/Night
const DAY_LENGTH := 600.0

# Texture Atlas
const ATLAS_SIZE := 16
const TILE_SIZE := 1.0 / 16.0
