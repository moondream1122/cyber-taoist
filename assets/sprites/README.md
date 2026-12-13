# res://assets/sprites/ — 正式像素美術資產目錄

本目錄存放 **pixelcore 生成的 PNG 精靈圖與圖集**。規則見 `AGENTS.md` §7「美術管線規範」。

## 目錄與尺寸契約

| 子目錄 | 內容 | 單幀尺寸 | 遊戲內 `scale` |
|---|---|---|---|
| `characters/` | 阿玄／紫霄／丹青（待機・移動・施法） | `32 x 32` | `Vector2(2.0, 2.0)` |
| `enemies/` | 賽博殭屍／故障紙人／怨靈伺服器 | `32 x 32` | `Vector2(2.0, 2.0)` |
| `bosses/` | 機械判官・崔珏 | `64 x 64` | `Vector2(2.5, 2.5)` |
| `weapons/` | 六把武器的持握圖示與彈體 | `32 x 32` | `Vector2(2.0, 2.0)` |
| `props/` | 數據石柱、過載電池桶、寶箱、傳送門、木樁、販賣台 | `32 x 32`（傳送門 `64 x 64`） | `2.0`（傳送門 `2.5`） |
| `tilesets/` | 地牢牆壁與地板地磚（`TileMapLayer` 用） | `32 x 32` | 由 `TileSet` 的 `tile_size` 決定 |

## 命名規範（建議）

```
characters/wanderer_idle_0.png       # 角色_動作_幀號
characters/wanderer_walk_0.png
enemies/cyber_zombie_idle_0.png
bosses/mechanical_judge_idle_0.png
weapons/fire_gun.png
props/overload_barrel.png
tilesets/dungeon_wall.png            # 或整張圖集 dungeon_tiles.png
```

序列幀請由 `_0` 連續編號，載入端會以 `AnimatedSprite2D` 依序播放。

## 匯入設定（強制）

每一張 PNG 的 `.import` 必須符合下列條件（`AGENTS.md` §7.3）：

```ini
[params]
mipmaps/generate=false
filter=false
```

並在節點上設定：

```gdscript
sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
```

## 安全降級（Zero-Crash Fallback）

程式端一律先 `ResourceLoader.exists(path)` 再載入；**圖檔不存在時會自動保留原本的程式幾何色塊**，
因此本目錄可以逐步補圖，任何時刻按 F5 都能正常運行。
