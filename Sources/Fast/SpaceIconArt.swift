// Modified for Cirrus. WebKit-only macOS fork.
import AppKit

@MainActor
enum SpaceIconArt {
    struct Entry {
        let arc: String
        let source: String
        let words: [String]
        let svg: String
    }

    static func art(_ symbol: String) -> NSImage? { Glyphs.art(symbol) }

    static let catalog: [String: Entry] = [
        "star.fill": Entry(arc: "star", source: "system", words: ["award", "favorite", "star", "звезда"], svg: ""),
        "bookmark.fill": Entry(arc: "bookmark", source: "system", words: ["banner", "bookmark", "flag", "tag", "закладка"], svg: ""),
        "heart.fill": Entry(arc: "heart", source: "system", words: ["2", "fav", "health", "heart", "life", "like", "сердце"], svg: ""),
        "flag.fill": Entry(arc: "flag", source: "system", words: ["flag", "флаг"], svg: ""),
        "bolt.fill": Entry(arc: "flash", source: "system", words: ["flash", "молния"], svg: ""),
        "triangle.fill": Entry(arc: "triangle", source: "system", words: ["triangle", "треугольник"], svg: ""),
        "asterisk": Entry(arc: "medical", source: "system", words: ["flower", "form", "medical", "звёздочка"], svg: ""),
        "bell.fill": Entry(arc: "notifications", source: "system", words: ["activity", "alert", "bell", "notification", "notifications", "колокольчик"], svg: ""),
        "lightbulb.fill": Entry(arc: "bulb", source: "system", words: ["bulb", "idea", "light", "simple", "лампочка"], svg: ""),
        "square.on.circle.fill": Entry(arc: "shapes", source: "system", words: ["circle", "designs", "forms", "shapes", "square", "templates", "фигуры"], svg: ""),
        "square.grid.2x2.fill": Entry(arc: "grid", source: "system", words: ["2", "grid", "layout", "сетка"], svg: ""),
        "circle.grid.3x3.fill": Entry(arc: "apps", source: "system", words: ["3x3", "apps", "dot", "drag", "grab", "grid", "menu", "приложения"], svg: ""),
        "square.3.layers.3d": Entry(arc: "layers", source: "system", words: ["layers", "stack", "two", "слои"], svg: ""),
        "cylinder.fill": Entry(arc: "server", source: "system", words: ["2", "coins", "data", "money", "server", "storage", "сервер"], svg: ""),
        "rectangle.stack.fill": Entry(arc: "albums", source: "system", words: ["2", "albums", "cover", "альбомы"], svg: ""),
        "square.fill.on.square.fill": Entry(arc: "copy", source: "system", words: ["copy", "копии"], svg: ""),
        "folder.fill": Entry(arc: "folder", source: "system", words: ["2", "folder", "папка"], svg: ""),
        "tray.fill": Entry(arc: "fileTrayFull", source: "system", words: ["file", "full", "tray", "лоток", "с", "файлами"], svg: ""),
        "calendar": Entry(arc: "calendar", source: "system", words: ["calendar", "календарь"], svg: ""),
        "envelope.fill": Entry(arc: "mail", source: "system", words: ["2", "email", "envelope", "mail", "почта"], svg: ""),
        "checkmark.square.fill": Entry(arc: "checkbox", source: "system", words: ["check", "checkbox", "checkmark", "confirm", "square", "галочка"], svg: ""),
        "doc.fill": Entry(arc: "document", source: "system", words: ["document", "документ"], svg: ""),
        "book.fill": Entry(arc: "book", source: "system", words: ["book", "книга"], svg: ""),
        "ellipsis.bubble.fill": Entry(arc: "chatBubbleEllipses", source: "system", words: ["bubble", "chat", "chatbubble", "ellipses", "сообщение"], svg: ""),
        "person.2.fill": Entry(arc: "people", source: "system", words: ["people", "люди"], svg: ""),
        "apple.terminal.fill": Entry(arc: "terminal", source: "system", words: ["console", "terminal", "терминал"], svg: ""),
        "wrench.and.screwdriver.fill": Entry(arc: "construction", source: "system", words: ["construct", "construction", "инструменты"], svg: ""),
        "square.fill": Entry(arc: "square", source: "system", words: ["form", "square", "квадрат"], svg: ""),
        "oval.portrait.fill": Entry(arc: "egg", source: "system", words: ["egg", "яйцо"], svg: ""),
        "circle.fill": Entry(arc: "ellipse", source: "system", words: ["ellipse", "sharp", "круг"], svg: ""),
        "moon.fill": Entry(arc: "moon", source: "system", words: ["dark", "mode", "moon", "night", "луна"], svg: ""),
        "sun.max.fill": Entry(arc: "sunny", source: "system", words: ["sunny", "солнце"], svg: ""),
        "globe.americas.fill": Entry(arc: "planet", source: "system", words: ["explore", "planet", "saturn", "space", "планета"], svg: ""),
        "leaf.fill": Entry(arc: "leaf", source: "system", words: ["leaf", "лист"], svg: ""),
        "cloud.fill": Entry(arc: "cloud", source: "system", words: ["cloud", "облако"], svg: ""),
        "pawprint.fill": Entry(arc: "paw", source: "system", words: ["animal", "paw", "pets", "лапа"], svg: ""),
        "basket.fill": Entry(arc: "bag", source: "system", words: ["1", "bag", "basket", "cart", "shopping", "корзина"], svg: ""),
        "gift.fill": Entry(arc: "gift", source: "system", words: ["1", "gift", "present", "подарок"], svg: ""),
        "bed.double.fill": Entry(arc: "bed", source: "system", words: ["bed", "кровать"], svg: ""),
        "fork.knife": Entry(arc: "restaurant", source: "system", words: ["cable", "cutlery", "fork", "knife", "restaurant", "приборы"], svg: ""),
        "dumbbell.fill": Entry(arc: "barbell", source: "system", words: ["barbell", "dumbell", "fitness", "training", "гантель"], svg: ""),
        "airplane": Entry(arc: "airplane", source: "system", words: ["airplane", "flight", "самолёт"], svg: ""),
        "music.note": Entry(arc: "musicalNote", source: "system", words: ["musical", "note", "notes", "музыка"], svg: ""),
        "paintpalette.fill": Entry(arc: "colorPallete", source: "system", words: ["color", "palette", "pallete", "палитра"], svg: ""),
        "video.fill": Entry(arc: "video", source: "system", words: ["video", "videocam", "видео"], svg: ""),
        "bandage.fill": Entry(arc: "bandage", source: "system", words: ["bandage", "plster", "repair", "пластырь"], svg: ""),
        "chevron.left.forwardslash.chevron.right": Entry(arc: "code", source: "system", words: ["code", "код"], svg: ""),
        "baseball.fill": Entry(arc: "baseball", source: "system", words: ["baseball", "бейсбол"], svg: ""),
        "cloud": Entry(arc: "cloudOutline", source: "system", words: ["cloud", "outline", "контур", "облако"], svg: ""),
        "map.fill": Entry(arc: "map", source: "system", words: ["map", "карта"], svg: ""),
        "flame.fill": Entry(arc: "bonfire", source: "system", words: ["bonfire", "костёр"], svg: ""),
        "cup.and.saucer.fill": Entry(arc: "pizza", source: "system", words: ["pizza", "пицца"], svg: ""),
        "theatermasks.fill": Entry(arc: "skull", source: "system", words: ["ghost", "hidden", "horror", "skull", "unknown", "череп"], svg: ""),
        "scroll.fill": Entry(arc: "receipt", source: "system", words: ["bill", "invoice", "purchase", "receipt", "чек"], svg: ""),
        "hand.thumbsup.fill": Entry(arc: "thumbsUp", source: "system", words: ["curved", "thumb", "thumbs", "up", "вверх", "палец"], svg: ""),
        "tram.fill": Entry(arc: "train", source: "system", words: ["train", "поезд"], svg: ""),
    ]
}
