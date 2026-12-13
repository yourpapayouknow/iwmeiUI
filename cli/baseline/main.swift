// 解析展示模式
import Base
let args = CommandLine.arguments.dropFirst()
if args.elementsEqual(["inspect"]) { Runner.inspect { Base() }; exit(0) }
guard args.count <= 1, ["", "profile", "bench", "dark", "light", "input"].contains(args.first ?? "") else { fatalError("baseline [profile|bench|dark|light|input]") }
Runner.run(args.first ?? "") { Base() }
