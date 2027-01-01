//
//  HostTests.swift
//  HostTests
//
//  Created by Justin Dayane  Gbadamassi on 5/15/26.
//

import Testing
@testable import Host

struct HostTests {
    // This are specific rule behavior tests
    @Test func lowCarbItem_isAllowed_forCarbControlDiet() async throws {
        // Write your test here and use APIs like `#expect(...)` to check expected conditions.
        let item = MenuItem(name: "Test Carb Compliant Meal", mealTimes: [.dinner], dishType: .main, attributes: .init(sodium: 20, carbs: 29, fluid: 39))
        let report = RulesEngine.evaluate([item], diet: .carbControl, mealTime: .dinner)
        #expect(report.allowedCount == 1)
        #expect(report.blockedCount == 0, "A compliant low carb item should have been allowed")
    }
    
    @Test func highCarbItem_isNotAllowed_forCarbControlDiet() async throws {
        let item = MenuItem(name: "Test Carb Non Compliant Meal", mealTimes: [.dinner], dishType: .main, attributes: .init(sodium: 20, carbs: 100, fluid: 100))
        let report = RulesEngine.evaluate([item], diet: .carbControl, mealTime: .dinner)
        #expect(report.allowedCount == 0)
        #expect(report.blockedCount == 1)
        
    }
    
    @Test func boundaryCase_isAllowed_forCarbControlDiet() async throws {
        // Write your test here and use APIs like `#expect(...)` to check expected conditions.
        let item = MenuItem(name: "Test Carb Compliant Meal", mealTimes: [.dinner], dishType: .main, attributes: .init(sodium: 20, carbs: 30, fluid: 39))
        let report = RulesEngine.evaluate([item], diet: .carbControl, mealTime: .dinner)
        #expect(report.allowedCount == 1)
        #expect(report.blockedCount == 0, "30g Carbs should still be allowed")
    }
    
    @Test func missingCarb_isAllowedforCarbControlDiet() async throws {
        let item = MenuItem(name: "Test Carb Compliant Meal", mealTimes: [.dinner], dishType: .main, attributes: .init(sodium: 20, carbs: nil, fluid: 39))
        let report = RulesEngine.evaluate([item], diet: .carbControl, mealTime: .dinner)
        #expect(report.allowedCount == 1)
        #expect(report.blockedCount == 0, "Missing carb data should currently pass")
    }
    
    // Factory Tests
    @Test func lowCarbConstraint_createsLowCarbRule() async throws {
        let rule = RuleFactory.rule(for: .lowCarb)
        #expect(rule != nil)
        #expect(rule is LowCarbRule)
    }
    
    @Test func lowSodiumConstraint_createsLowSodiumRule() async throws {
        let rule = RuleFactory.rule(for: .lowSodium)
        #expect(rule != nil)
        #expect(rule is LowSodiumRule)
    }
    
    @Test func vegetarianConstraint_createsVegetarianRule() async throws {
        let rule = RuleFactory.rule(for: .vegetarian)
        #expect(rule != nil)
        #expect(rule is VegetarianRule)
    }
    
    @Test func veganConstraint_createdNoRule() async throws {
        let rule = RuleFactory.rule(for: .vegan)
        #expect(rule == nil)
    }
    
    @Test func lowFatConstraint_createsNoRule() async throws {
        let rule = RuleFactory.rule(for: .lowFat)
        #expect(rule == nil)
    }
    
    // RulesEngine Intergration tests
    @Test func carbControlDiet_filtersMixedItemsCorrectly() async throws {
        let allowedItem = MenuItem(
            name: "Low Carb Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 100, carbs: 20, fluid: 50)
        )

        let blockedItem = MenuItem(
            name: "High Carb Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 100, carbs: 65, fluid: 50)
        )

        let unknownCarbItem = MenuItem(
            name: "Unknown Carb Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 100, carbs: nil, fluid: 50)
        )

        let report = RulesEngine.evaluate(
            [allowedItem, blockedItem, unknownCarbItem],
            diet: .carbControl,
            mealTime: .dinner
        )

        #expect(report.allowedCount == 2)
        if let blockedEval = report.blockedEvaluations.first(where: { $0.item.id == blockedItem.id }){
            #expect( blockedEval.failedRules.count == 1 )
        } else  {
            #expect(Bool(false))
        }
    }
    
    @Test func regularDiet_allowsAllItems() async throws {
        let allowedItem1 = MenuItem(
            name: "Low Carb Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 100, carbs: 20, fluid: 50)
        )
        let allowedItem2 = MenuItem(
            name: "High Carb Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 100, carbs: 100, fluid: 50)
        )
        let allowedItem3 = MenuItem(
            name: "High Sodium Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 500, carbs: 20, fluid: 50)
        )
        let allowedItem4 = MenuItem(
            name: "High fluid Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 100, carbs: 20, fluid: 50)
        )
        
        let report = RulesEngine.evaluate([allowedItem1, allowedItem2, allowedItem3, allowedItem4], diet: .regular, mealTime: .dinner)
        
        #expect(report.allowedCount == 4)
        #expect(report.blockedCount == 0)
    }
    
    @Test func cardiacDiet_usesLowFat_andLowSodium() async throws {
        let diet = Diet.cardiac
        #expect( diet.constraints.contains(.lowFat) && diet.constraints.contains(.lowSodium))
    }
    
    @Test func cardiacDiet_usesOnly_LowSodiumRule() async throws {
        // Because lowFat has yet to be implemented
        let rule1 = RuleFactory.rule(for: .lowSodium)
        let rule2 = RuleFactory.rule(for: .lowFat)
        
        
        #expect(rule1 is LowSodiumRule)
        #expect(rule2 == nil)
    }
    
    @Test func cardiacDiet_blocksHighSodiumItem_basedOnImplementedRule() async throws {
        let lowSodiumItem = MenuItem(
            name: "Low Sodium Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 200, carbs: 25, fluid: 50)
        )

        let highSodiumItem = MenuItem(
            name: "High Sodium Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 900, carbs: 25, fluid: 50)
        )

        let report = RulesEngine.evaluate(
            [lowSodiumItem, highSodiumItem],
            diet: .cardiac,
            mealTime: .dinner
        )

        #expect(report.allowedCount == 1)
        #expect(report.blockedCount == 1)
    }
    
    // Edge Case and Regression Coverage for RulesEngine
    @Test func emptyMenuItems_returnsEmptyReport() async throws {
        let report = RulesEngine.evaluate([], diet: .carbControl, mealTime: .dinner)

        #expect(report.allowedCount == 0)
        #expect(report.blockedCount == 0)
    }
    
    @Test func rulesEngine_evaluatesProvidedItems_withoutApplyingMealTimeFiltering() async throws {
        let item = MenuItem(
            name: "Low Carb Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 100, carbs: 20, fluid: 50)
        )

        let report = RulesEngine.evaluate([item], diet: .carbControl, mealTime: .breakfast)

        #expect(report.allowedCount == 1)
        #expect(report.blockedCount == 0)
    }
    
    // Testing Combination of constraints
    @Test func carbControlCardiacDiet_appliesLowCarbAndLowSodiumRules() async throws {
        let passesBoth = MenuItem(
            name: "Compliant Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 200, carbs: 20, fluid: 50)
        )

        let failsCarbsOnly = MenuItem(
            name: "High Carb Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 200, carbs: 50, fluid: 50)
        )

        let failsSodiumOnly = MenuItem(
            name: "High Sodium Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 900, carbs: 20, fluid: 50)
        )

        let failsBoth = MenuItem(
            name: "High Carb High Sodium Meal",
            mealTimes: [.dinner],
            dishType: .main,
            attributes: .init(sodium: 900, carbs: 50, fluid: 50)
        )

        let report = RulesEngine.evaluate(
            [passesBoth, failsCarbsOnly, failsSodiumOnly, failsBoth],
            diet: .carbControlCardiac,
            mealTime: .dinner
        )

        #expect(report.allowedCount == 1)
        #expect(report.blockedCount == 3)
//        print(failsBoth.id)
//        print(report.blockedEvaluations)
        if let failedEval = report.blockedEvaluations.first(where: { $0.item.id == failsBoth.id }) {
//            print(failedEval.item.name)
            #expect(failedEval.failedRules.count == 2)
        } else {
            #expect(Bool(false))
        }
    }
    
    @Test func anyMeal_Given_unimplementedRule() async throws {
        let meal = MenuItem(name: "Some Food", mealTimes: [.dinner], dishType: .main, attributes: .init(sodium: 100, carbs: 100, fluid: 500))
        let report = RulesEngine.evaluate([meal], diet: .regular, mealTime: .dinner, extraConstraints: [.fluidRestriction])
        
        #expect(report.hasAllowedItems == true, "The item should have been allowed")
        #expect(report.failureReasonCount.isEmpty, "There should be no failure reasons")
    }
    
    
    // TESTS ON THE GENERATOR
    
    
    //This test is documenting current behavior, not an endorsement of the final design
    @Test func generator_dropsMealTimeMismatchedItem() async throws {
//        let item1 = MenuItem(name: "Spaghetti", mealTimes: [.lunch], dishType: .main, attributes: .init(sodium: 100, carbs: 10, fluid: 500))
        let item = MenuItem(name: "Milk", mealTimes: [.dinner], dishType: .beverage, attributes: .init(sodium: 99, carbs: 10, fluid: 500))
        let item2 = MenuItem(name: "Control Milk", mealTimes: [.lunch], dishType: .beverage, attributes: .init(sodium: 100, carbs: 10, fluid: 500))
        
        let tray = Tray(diet: .carbControl, time: .lunch, items: [], createdAt: .now, extraConstraints: [])
        
        let generatedTray = DefaultTrayGenerator.generate(from: [item, item2], for: tray)
        
        // Lets check that the meal would have passed through the engine using the same diet as the tray (Diet Match check)
        #expect(RulesEngine.evaluate([item], diet: .carbControl, mealTime: .lunch).hasAllowedItems)
        
        // Checking that allowed item only has 1 item
        #expect(generatedTray.traces[2].reason == "Only one allowed candidate existed")
        
        // Checking that the control item is picked
        if let pickedItem = generatedTray.tray.items.first {
            #expect(pickedItem.id == item2.id)
        } else {
            #expect(Bool(false), "The tray should have contained at least one item")
        }
        
    }
    
    @Test func generatorSodiumTieBreaksWithLowerCarbs() async throws {
        let lowerCarbItem = MenuItem(name: "Lower Carb Item", mealTimes: [.lunch], dishType: .beverage, attributes: .init(sodium: 50, carbs: 20, fluid: 100))
        let higherCarbItem = MenuItem(name: "Higher Carb Item", mealTimes: [.lunch], dishType: .beverage, attributes: .init(sodium: 50, carbs: 22, fluid: 100))
        
        // Assertion 1: Both items must pass the diet
        #expect(RulesEngine.evaluate([lowerCarbItem, higherCarbItem], diet: .carbControl, mealTime: .lunch).blockedCount == 0)
        
        let tray = DefaultTrayGenerator.generate(from: [lowerCarbItem, higherCarbItem], for: Tray(diet: .carbControl, time: .lunch))
        
        // Assertion 2: The generated tray contains the lower carb item
        #expect(tray.tray.items.contains(where: { $0.name == lowerCarbItem.name }))
        
        // Assertion 3: The higher carb item is absent
        #expect(!tray.tray.items.contains(where: { $0.name == higherCarbItem.name }))
        
    }
    
    @Test func generatorNoCompliantItem() async throws {
        let juice = MenuItem(name: "Orange Juice", mealTimes: [.breakfast, .lunch, .dinner], dishType: .beverage, attributes: .init(sodium: 50, carbs: 31, fluid: 100))
        
        #expect(RulesEngine.evaluate([juice], diet: .carbControl, mealTime: .lunch).allowedCount == 0)
        
        let generatedTray = DefaultTrayGenerator.generate(from: [juice], for: Tray(diet: .carbControl, time: .lunch))
        
        #expect(!generatedTray.tray.items.contains(where: { $0.dishType == juice.dishType }))
        
        if let trace = generatedTray.traces.first(where: { $0.category == juice.dishType}) {
            #expect(trace.reason == "Candidates existed for this meal time and dish type but none pass the constraints")
        }
        else { #expect(Bool(false), "No trace found for \(juice.dishType)")}
    
    }
    
    // This test is to document the current behavior. It is not an endorsement of the current design
    @Test("sortedFailureReasons groups by exact reason string rather than rule failed and sorted by count descending")
    func sortedFailureReasonsCurrentBehavior() async throws {
        // Counts are distinct (2 and 1) on purpose, so this test pins grouping and count ordering only.
        // Tie ordering (reason text ascending) is covered by sortedFailureReasons_breaksCountTiesByReasonAscending.
        let item1 = MenuItem(name: "Mangu", mealTimes: [.lunch], dishType: .main, attributes: .init(sodium: 101, carbs: 32))
        let item2 = MenuItem(name: "Yuca", mealTimes: [.lunch], dishType: .main, attributes: .init(sodium: 100, carbs: 32))
        let item3 = MenuItem(name: "Mofongo", mealTimes: [.lunch], dishType: .main, attributes: .init(sodium:99, carbs: 36))
        
        let report = RulesEngine.evaluate([item1, item2, item3], diet: .carbControl, mealTime: .lunch)
        
        #expect(report.sortedFailureReasons.map(\.reason) == ["Low Carb : Carbs 32g exceeds limit of 30g", "Low Carb : Carbs 36g exceeds limit of 30g"])
        #expect(report.sortedFailureReasons.map(\.count) == [2, 1])
    }
    
    @Test("Duplicate static .vegetarian constraint yields one failure")
    func dedupeStaticConstraint() async throws {
        let sancocho = MenuItem(name: "Dominican Sancocho", mealTimes: [.breakfast, .lunch, .dinner], dishType: .main, tags: [.containsMeat])
        let report = RulesEngine.evaluate([sancocho], diet: .regular, mealTime: .lunch, extraConstraints: [.vegetarian, .vegetarian])
        
        let evaluation = try #require(report.evaluations.first)
        #expect(evaluation.failedRules.count == 1)
        
    }
    
    @Test("Separate same-name Constraint values are not deduplicated")
    func dedupeSameNameConstraint() async throws {
        let sancocho = MenuItem(name: "Dominican Sancocho", mealTimes: [.breakfast, .lunch, .dinner], dishType: .main, tags: [.containsMeat])
        let report = RulesEngine.evaluate([sancocho], diet: .regular, mealTime: .lunch, extraConstraints: [.vegetarian, Constraint(name: "Vegetarian", type: .preference)])
        
        let evaluation = try #require(report.evaluations.first)
        #expect (evaluation.failedRules == ["Vegetarian : Item contains meat", "Vegetarian : Item contains meat"])
    }
    
    @Test("Duplicate failure entries inflates reason count above blocked item count")
    func duplicateFailureEntries() async throws {
        let shanshanga = MenuItem(name: "Shanshanga meat", mealTimes: [.lunch, .dinner], dishType: .main, tags: [.containsMeat])
        let report = RulesEngine.evaluate([shanshanga], diet: .regular, mealTime: .lunch, extraConstraints: [.vegetarian, Constraint(name: "Vegetarian", type: .preference)])
        #expect(report.failureReasonCount["Vegetarian : Item contains meat"] == 2)
        #expect(report.sortedFailureReasons.count == 1)
        #expect(report.blockedCount == 1)
    }
    
    // This test is to document the current behavior. It is not an endorsement of the current design
    @Test("Generator ranks missing Carb item last when sodium ties")
    func generatorMissingCarbItemRanking() async throws {
        let chinola = MenuItem(name: "Passion Fruit Juice", mealTimes: [.lunch], dishType: .beverage, attributes: .init(sodium: 200, carbs: 20))
        let jamaica = MenuItem(name: "Hibiscus Juice", mealTimes: [.lunch], dishType: .beverage, attributes: .init(sodium: 200, carbs: nil))
        
        let report = RulesEngine.evaluate([chinola, jamaica], diet: .carbControl, mealTime: .lunch)
        
        #expect(report.blockedCount == 0)
        let genTray = DefaultTrayGenerator.generate(from: [chinola, jamaica], for: Tray(diet: .carbControl, time: .lunch))
        
        let item = try #require(genTray.tray.items.first)
        #expect(item.id == chinola.id)
        
        let trace = try #require(genTray.traces.first(where: { $0.category == chinola.dishType }))
        #expect(trace.reason == "There were multiple allowed candidates; the heuristic selected the best one")
    }
    
    // This test is to document the current behavior. It is not an endorsement of the current design
    @Test("Vegetarian Rules allowed untagged item and blocks item tagged .containsMeat")
    func vegetarianRule_allowsUntaggedItem_blocksMeatItem() async throws {
        let shanshanga = MenuItem(name: "Shanshanga meat", mealTimes: [.lunch, .dinner], dishType: .main, tags: [.containsMeat])
        let falafel = MenuItem(name: "Falafel", mealTimes: [.lunch, .dinner], dishType: .main, tags: [])
        
        let report = RulesEngine.evaluate([shanshanga, falafel], diet: .regular, mealTime: .lunch, extraConstraints: [.vegetarian])
        
        #expect(report.allowedCount == 1)
        let allowed = try #require(report.allowedItems.first)
        #expect(allowed.id == falafel.id)
        
        #expect(report.blockedCount == 1)
        let blocked = try #require(report.blockedEvaluations.first?.item)
        #expect(blocked.id == shanshanga.id)
    }
    
    // This test is to document the current behavior. It is not an endorsement of the current design
    @Test func generatorMissingSodiumRanking() async throws {
        let itemA = MenuItem(name: "Item A", mealTimes: [.lunch], dishType: .main, attributes: .init(sodium: nil, carbs: 10))
        let itemB = MenuItem(name: "Item B", mealTimes: [.lunch], dishType: .main, attributes: .init(sodium: 500, carbs: 25))
        
        let report = RulesEngine.evaluate([itemA, itemB], diet: .carbControl, mealTime: .lunch)
        #expect(report.blockedCount == 0)
        
        let genTray = DefaultTrayGenerator.generate(from: [itemA, itemB], for: Tray(diet: .carbControl, time: .lunch))
        
        let selected = try #require(genTray.tray.items.first)
        #expect(selected.id == itemB.id)
        
        let trace = try #require(genTray.traces.first(where: { $0.category == itemA.dishType }))
        #expect(trace.reason == "There were multiple allowed candidates; the heuristic selected the best one")
    }
    
    @Test("sortedFailureReasons sorts by count descending, then breaks ties by reason text ascending")
    func sortedFailureReasons_breaksCountTiesByReasonAscending() async throws {
        let mangu = MenuItem(name: "Mangu", mealTimes: [.lunch, .dinner], dishType: .main, attributes: .init(sodium: 300, carbs: 38))
        let malanga = MenuItem(name: "Malanga", mealTimes: [.lunch, .dinner], dishType: .main, attributes: .init(sodium: 300, carbs: 36))
        let mofongo = MenuItem(name: "Mofongo", mealTimes: [.lunch, .dinner], dishType: .main, attributes: .init(sodium: 300, carbs: 39))
        let yuka = MenuItem(name: "Yuka Frita", mealTimes: [.lunch, .dinner], dishType: .main, attributes: .init(sodium: 300, carbs: 45))
        let yuka2 = MenuItem(name: "Yuka Alorno", mealTimes: [.lunch, .dinner], dishType: .main, attributes: .init(sodium: 300, carbs: 45))

        
        let report = RulesEngine.evaluate([mangu, malanga, mofongo], diet: .carbControl, mealTime: .lunch)
        let report2 = RulesEngine.evaluate([mangu, malanga, mofongo, yuka, yuka2], diet: .carbControl, mealTime: .lunch)
        
        #expect(report.sortedFailureReasons.map(\.reason) == ["Low Carb : Carbs 36g exceeds limit of 30g", "Low Carb : Carbs 38g exceeds limit of 30g", "Low Carb : Carbs 39g exceeds limit of 30g"])
        #expect(report2.sortedFailureReasons.map(\.reason) == ["Low Carb : Carbs 45g exceeds limit of 30g", "Low Carb : Carbs 36g exceeds limit of 30g", "Low Carb : Carbs 38g exceeds limit of 30g", "Low Carb : Carbs 39g exceeds limit of 30g"])
        
        
    }
}
