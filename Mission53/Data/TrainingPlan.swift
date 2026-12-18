import Foundation

struct Exercise: Identifiable, Equatable {
    let id: String
    let name: String
    let muscles: String
    let instruction: String
    let caution: String
    let alternative: String
    let symbol: String
    let seconds: Bool
    let amounts: [Int]
    let perSide: Bool
    func dose(week: Int) -> String {
        let amount = amounts[max(0, min(week - 1, amounts.count - 1))]
        return "\(amount) \(seconds ? "sec" : "reps")\(perSide ? " / side" : "")"
    }
}

struct Mission: Identifiable {
    var id: Int { day }
    let day: Int
    let title: String
    let focus: String
    let exercises: [String]
    let walking: Bool
    let recovery: Bool
    var week: Int { (day - 1) / 7 + 1 }
    var phase: String {
        ["Boot Camp", "Build", "Forge", "Final Push"][week - 1]
    }
    var walkingMinutes: Int { [10, 15, 20, 25][week - 1] }
    var maxSets: Int { [1, 2, 2, 3][week - 1] }
}

enum TrainingPlan {
    static let library: [Exercise] = [
        .init(id:"chair", name:"Chair sit-to-stand", muscles:"Quadriceps • glutes", instruction:"Use a firm chair against a wall. Rise slowly, using arms if needed, then sit gently. Keep the motion shallow and comfortable.", caution:"Avoid deep knee flexion or increasing knee or back pain.", alternative:"Seated knee extensions, if comfortable.", symbol:"chair.lounge", seconds:false, amounts:[6,8,12,15], perSide:false),
        .init(id:"push", name:"Wall push-up", muscles:"Chest • triceps", instruction:"Place hands on wall at shoulder height. Bend elbows slowly, then press away while breathing out.", caution:"Avoid weight-bearing through a painful or recovering wrist or elbow unless cleared.", alternative:"Shoulder blade squeezes.", symbol:"figure.strengthtraining.traditional", seconds:false, amounts:[6,8,12,15], perSide:false),
        .init(id:"counter", name:"Countertop push-up", muscles:"Chest • triceps", instruction:"Use a fixed, sturdy countertop. Keep the body aligned and lower slowly.", caution:"Optional only with explicit readiness and arm clearance; do not progress through pain.", alternative:"Wall push-up.", symbol:"figure.strengthtraining.traditional", seconds:false, amounts:[6,8,10,12], perSide:false),
        .init(id:"march", name:"Supported standing march", muscles:"Hips • balance", instruction:"Hold a counter and alternate small knee lifts at a comfortable pace.", caution:"Stop if balance or nerve symptoms worsen.", alternative:"Seated march.", symbol:"figure.walk", seconds:true, amounts:[20,30,40,45], perSide:false),
        .init(id:"seatedMarch", name:"Seated march", muscles:"Hip flexors • endurance", instruction:"Sit upright with feet on the floor. Lift one knee at a time gently.", caution:"Keep motion small if the back or hip is sensitive.", alternative:"Gentle ankle pumps.", symbol:"chair", seconds:true, amounts:[20,30,40,45], perSide:false),
        .init(id:"calf", name:"Supported calf raise", muscles:"Calves • ankles", instruction:"Hold a counter, lift both heels gently and lower slowly.", caution:"Skip if foot or ankle symptoms increase.", alternative:"Seated ankle pumps.", symbol:"figure.stand", seconds:false, amounts:[8,10,12,15], perSide:false),
        .init(id:"side", name:"Standing lateral leg raise", muscles:"Hip abductors • balance", instruction:"Hold support and raise one leg a small distance sideways without leaning.", caution:"Avoid provoking hip or radiating back pain.", alternative:"Seated march.", symbol:"figure.stand", seconds:false, amounts:[6,8,10,12], perSide:true),
        .init(id:"knee", name:"Seated knee extension", muscles:"Quadriceps", instruction:"Sit upright and straighten one knee comfortably, then lower slowly.", caution:"Do not force full extension or snap the knee.", alternative:"Ankle pumps.", symbol:"chair", seconds:false, amounts:[6,8,10,12], perSide:true),
        .init(id:"angel", name:"Wall angel", muscles:"Shoulders • upper back", instruction:"Raise and lower arms within an easy range while standing near a wall.", caution:"Do not force overhead motion or arch the back.", alternative:"Shoulder blade squeezes.", symbol:"figure.cooldown", seconds:false, amounts:[6,8,10,12], perSide:false),
        .init(id:"hip", name:"Standing hip extension", muscles:"Glutes • stability", instruction:"Hold a counter. Move one leg slightly behind you without arching your back.", caution:"Stop if the movement triggers radiating pain.", alternative:"Supported standing march.", symbol:"figure.stand", seconds:false, amounts:[6,8,10,12], perSide:true),
        .init(id:"squeeze", name:"Shoulder blade squeeze", muscles:"Upper back • posture", instruction:"Gently draw your shoulder blades together, release and breathe normally.", caution:"Avoid raising shoulders or forcing the movement.", alternative:"Gentle shoulder rolls.", symbol:"figure.cooldown", seconds:false, amounts:[8,10,12,15], perSide:false),
        .init(id:"balance", name:"Supported balance stance", muscles:"Balance • coordination", instruction:"With both hands near stable support, place one foot slightly ahead of the other.", caution:"Do not close your eyes or remove support.", alternative:"Seated march.", symbol:"figure.stand", seconds:true, amounts:[15,20,25,30], perSide:true),
        .init(id:"brace", name:"Gentle abdominal brace", muscles:"Core • posture", instruction:"Stand supported and gently tighten your abdomen while continuing to breathe. Release after five seconds.", caution:"Do not hold breath or strain.", alternative:"Relaxed seated breathing.", symbol:"lungs", seconds:false, amounts:[5,5,5,5], perSide:false),
        .init(id:"ankle", name:"Seated ankle pumps", muscles:"Ankle mobility", instruction:"Sit comfortably and slowly point and flex your feet.", caution:"Keep movement pain-free.", alternative:"Rest comfortably.", symbol:"figure.cooldown", seconds:false, amounts:[10,10,10,10], perSide:false),
        .init(id:"roll", name:"Shoulder rolls", muscles:"Shoulder mobility", instruction:"Slowly circle shoulders in a comfortable range.", caution:"Skip any painful direction.", alternative:"Relaxed breathing.", symbol:"figure.cooldown", seconds:false, amounts:[10,10,10,10], perSide:false),
        .init(id:"walk", name:"Easy walking", muscles:"Cardiovascular endurance", instruction:"Walk on flat ground at a conversational pace. Short bouts are fine.", caution:"Follow clinician limits; stop for warning symptoms.", alternative:"Seated marching or rest.", symbol:"figure.walk", seconds:true, amounts:[600,900,1200,1500], perSide:false)
    ]
    static func exercise(_ id: String) -> Exercise? { library.first { $0.id == id } }
    static let missions: [Mission] = (1...28).map { day in
        let i = (day - 1) % 7
        let titles = ["Upper-body strength","Cardio & mobility","Lower-body strength","Active recovery","Full-body circuit","Endurance walk","Rest & recovery"]
        let focuses = ["Controlled movement","Comfortable conditioning","Joint-friendly function","Gentle mobility","Functional strength","Easy walking","Recovery and assessment"]
        let ids = [["push","squeeze","angel","brace"],["walk","seatedMarch","roll","ankle"],["chair","calf","hip","knee","side","balance"],["roll","ankle"],["push","chair","squeeze","calf","seatedMarch"],["walk","roll"],[]]
        return Mission(day: day, title: titles[i], focus: focuses[i], exercises: ids[i], walking: i == 1 || i == 5, recovery: i == 3 || i == 6)
    }
    static func nextDay(completed: Set<Int>) -> Int? { (1...28).first { !completed.contains($0) } }
    static func options(for mission: Mission, clearedProgression: Bool) -> Int { clearedProgression ? mission.maxSets : 1 }
}
