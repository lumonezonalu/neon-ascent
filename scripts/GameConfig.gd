class_name GameConfig
extends RefCounted

# Logical playfield bounds (centered in viewport; adapts to any iPhone aspect ratio)
const BASE_WIDTH: float = 390.0
const BASE_HEIGHT: float = 844.0
const TRACK_MARGIN: float = 24.0
const PLAYER_Y_RATIO: float = 0.74

# Speed & difficulty curve (pixels per second)
const BASE_SCROLL_SPEED: float = 340.0
const MAX_SCROLL_SPEED: float = 760.0
const SPEED_ACCEL_PER_SEC: float = 7.5
const DASH_SPEED_MULT: float = 2.65
const DASH_DURATION: float = 1.65

# Energy & combo
const ENERGY_MAX: float = 100.0
const ENERGY_PASSIVE_PER_SEC: float = 4.5
const ENERGY_CRYSTAL: float = 22.0
const ENERGY_GRAZE: float = 26.0
const COMBO_TIMEOUT: float = 3.2

# Player feel
const PLAYER_RADIUS: float = 15.0
const GRAZE_EXTRA_RADIUS: float = 28.0
const DRAG_SENSITIVITY: float = 1.12
const KEYBOARD_SPEED: float = 420.0

# Neon Palette
const COL_BG := Color(0.039, 0.047, 0.086, 1.0)
const COL_GRID := Color(0.11, 0.17, 0.30, 0.45)
const COL_PLAYER := Color(0.28, 0.95, 1.0, 1.0)
const COL_PLAYER_DASH := Color(1.0, 0.90, 0.30, 1.0)
const COL_SHIELD := Color(0.35, 1.0, 0.65, 0.9)
const COL_OBSTACLE_STATIC := Color(1.0, 0.22, 0.48, 1.0)
const COL_OBSTACLE_MOVING := Color(1.0, 0.58, 0.16, 1.0)
const COL_CRYSTAL := Color(0.25, 0.92, 1.0, 1.0)
const COL_GRAZE := Color(1.0, 0.88, 0.35, 1.0)
