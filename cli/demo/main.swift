// 解析展示模式
import Gallery
let args = CommandLine.arguments.dropFirst()
guard args.count <= 1, ["", "bench", "dark", "light"].contains(args.first ?? "") else { fatalError("demo [bench|dark|light]") }
Runner.run(args.first ?? "") { Gallery() }
