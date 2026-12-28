import Foundation
import SwiftUIRoutes

struct Album: Identifiable, Hashable, Routable, Sendable {
    let id: String
    let title: String
    let artist: String
    let year: Int
    let description: String

    var route: Route {
        Route("/album/\(id)", ["id": id])
    }
}

enum AlbumStore {
    static let library: [Album] = [
        Album(id: "midnight-blue", title: "Midnight Blue", artist: "The Skylines", year: 2023,
              description: "An atmospheric mix of downtempo beats and analog synths perfect for late night drives."),
        Album(id: "sunrise-drive", title: "Sunrise Drive", artist: "Aurora Fields", year: 2021,
              description: "Gorgeous indie pop arrangements with shimmering guitars and layered harmonies."),
        Album(id: "golden-hour", title: "Golden Hour", artist: "Lumen", year: 2022,
              description: "A collection of upbeat electronic tracks blending retro drum machines with modern production."),
        Album(id: "echoes", title: "Echoes", artist: "Signal & Noise", year: 2020,
              description: "Cinematic post-rock built around sweeping crescendos and intricate guitar textures."),
        Album(id: "paper-planes", title: "Paper Planes", artist: "Mira Vale", year: 2018,
              description: "Fingerpicked guitar and layered vocals trace a train journey through the mountains."),
        Album(id: "signal-fires", title: "Signal Fires", artist: "North Channel", year: 2019,
              description: "A brass quartet answers electric guitar riffs on this live studio recording."),
        Album(id: "low-tide", title: "Low Tide", artist: "Tidal Atlas", year: 2022,
              description: "Field recordings from the shore blend into soft piano and strings."),
        Album(id: "open-circuit", title: "Open Circuit", artist: "Static Bloom", year: 2024,
              description: "Syncopated drum machines and bright arpeggios drive these late-night dance tracks."),
        Album(id: "violet-sky", title: "Violet Sky", artist: "The Sundials", year: 2015,
              description: "Close harmonies float above a twelve-string guitar and a brushed snare."),
        Album(id: "juniper", title: "Juniper", artist: "Wren Park", year: 2017,
              description: "A collection of folk songs recorded in a cabin over one long summer."),
        Album(id: "harbor-lights", title: "Harbor Lights", artist: "Oliver Reed Trio", year: 2020,
              description: "Piano, bass and drums trade melodies over a slow swing."),
        Album(id: "quiet-motion", title: "Quiet Motion", artist: "Silver Current", year: 2016,
              description: "Sustained cello notes weave through a shifting pattern of muted keys."),
        Album(id: "night-market", title: "Night Market", artist: "Lantern Club", year: 2021,
              description: "Hand percussion and electric bass bring the sounds of a city square into the studio."),
        Album(id: "soft-focus", title: "Soft Focus", artist: "Valley Lines", year: 2023,
              description: "Hazy guitars and an old tape machine give these pop songs their warm edges."),
        Album(id: "overland", title: "Overland", artist: "Westbound", year: 2014,
              description: "Pedal steel and harmonica carry stories from a cross-country drive."),
        Album(id: "glass-house", title: "Glass House", artist: "Mosaic Room", year: 2022,
              description: "A chamber ensemble plays six short pieces for woodwinds and marimba."),
        Album(id: "parallel-lines", title: "Parallel Lines", artist: "Twin Pines", year: 2019,
              description: "Two songwriters trade verses above a steady drumbeat."),
        Album(id: "winter-garden", title: "Winter Garden", artist: "Rosa Vale", year: 2018,
              description: "Solo piano sketches follow the changing light of a winter afternoon."),
        Album(id: "red-clay", title: "Red Clay", artist: "Southern Relay", year: 2012,
              description: "A stripped-back set of electric blues recorded in a single take."),
        Album(id: "lost-frequencies", title: "Lost Frequencies", artist: "Wave Index", year: 2020,
              description: "Fragments of shortwave radio drift between deep bass and spacious drum loops."),
        Album(id: "sunlit-steps", title: "Sunlit Steps", artist: "Orchid Lane", year: 2021,
              description: "A lively set of guitar duets with handclaps and upright bass."),
        Album(id: "high-water", title: "High Water", artist: "The Rivermaps", year: 2017,
              description: "A roots-rock quartet stretches its songs into long instrumental passages."),
        Album(id: "moon-pool", title: "Moon Pool", artist: "Pearl Lake", year: 2024,
              description: "Vocal loops circle a gentle pulse of plucked strings."),
        Album(id: "silver-lining", title: "Silver Lining", artist: "Nova Street", year: 2016,
              description: "A horn section punctuates a run of breezy soul songs."),
        Album(id: "last-train", title: "Last Train", artist: "Platform Nine", year: 2011,
              description: "A night of intimate jazz standards captured at a neighborhood club."),
        Album(id: "wild-honey", title: "Wild Honey", artist: "Summer Finch", year: 2022,
              description: "Acoustic pop melodies unfold over mandolin and brushed drums."),
        Album(id: "tessellations", title: "Tessellations", artist: "Vector Field", year: 2019,
              description: "Patterns of prepared piano and modular synth click into unexpected rhythms."),
        Album(id: "half-light", title: "Half Light", artist: "River Bell", year: 2015,
              description: "An alto voice and a nylon-string guitar share the spotlight on a set of ballads."),
        Album(id: "side-streets", title: "Side Streets", artist: "The Cornerstones", year: 2020,
              description: "Bright organ chords and a walking bass line set the pace for a city stroll."),
        Album(id: "ocean-floor", title: "Ocean Floor", artist: "Marina West", year: 2023,
              description: "Low strings and wordless vocals swell over slow-moving electronic textures."),
        Album(id: "northern-lines", title: "Northern Lines", artist: "Polar Radio", year: 2018,
              description: "A travel diary told through shimmering guitars and distant choirs."),
        Album(id: "lanterns", title: "Lanterns", artist: "Hollow Wood", year: 2013,
              description: "Banjo, fiddle and three-part harmonies fill a small concert hall."),
        Album(id: "wide-awake", title: "Wide Awake", artist: "Night Shift", year: 2021,
              description: "A fast set of angular guitar pop with punchy drums."),
        Album(id: "slow-orbit", title: "Slow Orbit", artist: "Satellite Choir", year: 2017,
              description: "Sparse harmonies hover over slowly evolving keyboard chords."),
        Album(id: "paper-moon", title: "Paper Moon", artist: "Willow Hart", year: 2022,
              description: "Story songs about small-town life, arranged for voice and string quartet."),
        Album(id: "watercolors", title: "Watercolors", artist: "Lou Vega Quartet", year: 2016,
              description: "Trumpet and vibraphone trade phrases on a set of original jazz tunes."),
        Album(id: "tunnel-vision", title: "Tunnel Vision", artist: "Transit Loop", year: 2020,
              description: "A hypnotic bass riff threads together eight instrumental tracks."),
        Album(id: "summer-rain", title: "Summer Rain", artist: "Palm Court", year: 2023,
              description: "Soft percussion and warm electric piano accompany a collection of bossa nova songs."),
        Album(id: "night-ferry", title: "Night Ferry", artist: "Sea Glass", year: 2014,
              description: "A harbor soundscape fades into an acoustic concert for guitar and double bass."),
        Album(id: "zenith", title: "Zenith", artist: "Yellow Arch", year: 2024,
              description: "A full orchestra joins a rock trio for a sweeping concert finale.")
    ]

    static func album(id: String) -> Album? {
        library.first { $0.id == id }
    }
}
