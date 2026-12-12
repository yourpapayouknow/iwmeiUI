// 解析展示模式
import Gallery
let args = CommandLine.arguments.dropFirst()
guard args.count <= 1, ["", "bench", "dark", "light", "shell", "solid", "metal", "stages", "input"].contains(args.first ?? "") else { fatalError("demo [bench|dark|light|shell|solid|metal|stages|input]") }
if let mode = args.first, ["shell", "solid", "metal", "stages"].contains(mode) { Runner.run(mode) { Shell() } }
else { Runner.run(args.first ?? "") { Gallery() } }
