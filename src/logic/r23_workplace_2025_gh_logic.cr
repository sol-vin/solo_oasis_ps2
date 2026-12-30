# R23: `workplace-2025-gh` — 5-Frame CRT Static Grain Overlay

require "citrine"
require "../shared/constants"
require "../shared/palette"
require "../shared/room_registry"
require "../shared/room_base"

module SoloOasis
  class WorkplaceLogic
    @base : RoomBase
    @static_sheet : SpriteSheet

    def initialize(@base : RoomBase)
      @static_sheet = SpriteSheet.load(
        @base.asset_path("static.cbt"),
        WorkplaceItems::STATIC_SHEET_COLS,
        WorkplaceItems::STATIC_SHEET_ROWS
      )
    end

    def step(dt : Float32) : Nil
    end

    def draw_2d_extra : Nil
      if @static_sheet.valid?
        f = (@base.room_time / WorkplaceItems::FRAME_DURATION_SEC).to_i32 % WorkplaceItems::STATIC_FRAME_COUNT
        @static_sheet.draw(f, 0, 0, width: Config::SCREEN_WIDTH, height: Config::SCREEN_HEIGHT, tint: Palette::WORKPLACE_STATIC_TINT)
      end
      nil
    end

    def on_exit : Nil
    end
  end
end
