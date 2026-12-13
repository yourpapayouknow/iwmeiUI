// 解析展示模式
import Gallery
let args = CommandLine.arguments.dropFirst()
if args.elementsEqual(["inspect"]) { Runner.inspect { Gallery() }; exit(0) }
if args.elementsEqual(["inspect-shell"]) { Runner.inspect { Shell() }; exit(0) }
guard args.count <= 1, ["", "profile", "bench", "dark", "light", "shell", "solid", "metal", "stages", "input"].contains(args.first ?? "") else { fatalError("demo [profile|bench|dark|light|shell|solid|metal|stages|input]") }
if let mode = args.first, ["shell", "solid", "metal", "stages"].contains(mode) { Runner.run(mode) { Shell() } }
else { Runner.run(args.first ?? "") { Gallery() } }
