// 解析展示模式
import Base
let args = CommandLine.arguments.dropFirst()
guard args.count <= 1, ["", "bench", "dark", "light"].contains(args.first ?? "") else { fatalError("baseline [bench|dark|light]") }
Runner.run(args.first ?? "") { Base() }
