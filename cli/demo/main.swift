// 解析展示模式
import Gallery
let args = CommandLine.arguments.dropFirst()
guard args.count <= 1, ["", "bench", "dark", "light", "shell", "solid", "metal", "input"].contains(args.first ?? "") else { fatalError("demo [bench|dark|light|shell|solid|metal|input]") }
if let mode = args.first, ["shell", "solid", "metal"].contains(mode) { Runner.run(mode) { Shell() } }
else { Runner.run(args.first ?? "") { Gallery() } }
