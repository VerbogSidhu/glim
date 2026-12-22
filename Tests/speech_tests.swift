@MainActor func speechTests(_ check: (Bool, String) -> Void) {
    let all: [Speech] = [.aside, .idle, .line, .keep]
    check(all.allSatisfy { $0.mayReplace(nil) }, "an empty bubble takes any line")
    check(all.filter { Speech.aside.mayReplace($0) } == [.aside], "singing along only follows more singing")
    check(all.filter { Speech.idle.mayReplace($0) } == [.aside, .idle, .line], "a passing remark waits for a poem or a dream")
    check(all.allSatisfy { Speech.line.mayReplace($0) && Speech.keep.mayReplace($0) }, "answers and keepers show straight away")
}
