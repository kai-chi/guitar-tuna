import Testing
@testable import GuitarTuna

struct NoteReadingTests {
    @Test func a440IsA4InTune() {
        let r = NoteReading(frequency: 440)
        #expect(r.name == "A4")
        #expect(abs(r.cents) < 0.001)
    }

    @Test func screenshotReading() {
        let r = NoteReading(frequency: 102.6)
        #expect(r.letter == "G")
        #expect(r.accidental == "♯")
        #expect(r.octave == 2)
        #expect(abs(r.cents - -20.6) < 0.1)
    }

    @Test(arguments: [
        (82.41, "E2"), (110.0, "A2"), (146.83, "D3"), (196.0, "G3"), (246.94, "B3"), (329.63, "E4"),
        (261.63, "C4"), (30.87, "B0"),
    ])
    func guitarAndEdgeNotes(frequency: Double, name: String) {
        let r = NoteReading(frequency: frequency)
        #expect(r.name == name)
        #expect(abs(r.cents) < 1)
    }

    @Test func centsStayWithinHalfSemitone() {
        var f = 60.0
        while f < 1200 {
            #expect(abs(NoteReading(frequency: f).cents) <= 50.0001)
            f *= 1.0123
        }
    }
}
