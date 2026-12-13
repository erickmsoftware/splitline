import Toybox.Lang;
import Toybox.Test;

(:test)
function testDefaultStageCounts(logger as Test.Logger) as Boolean {
    var model = new RaceModel();

    model.formatIndex = 0; // Full Race
    model.rebuildDefaultStages();
    Test.assertEqual(model.stages.size(), 24);

    model.formatIndex = 1; // Half Sim
    model.rebuildDefaultStages();
    Test.assertEqual(model.stages.size(), 12);

    model.formatIndex = 2; // Doubles
    model.rebuildDefaultStages();
    Test.assertEqual(model.stages.size(), 24);
    return true;
}

(:test)
function testApplySyncedPlanFromPhone(logger as Test.Logger) as Boolean {
    var model = new RaceModel();
    var payload = {
        "goal" => 4200,
        "segs" => [
            { "c" => "R1", "n" => "Run 1", "s" => "1000m", "t" => 230 },
            { "c" => "TZ1", "n" => "Roxzone", "s" => "Transition", "t" => 20 },
            { "c" => "SK", "n" => "SkiErg", "s" => "1000m", "t" => 245 }
        ]
    };
    model.applySyncedPlan(payload);
    Test.assertEqual(model.hasSyncedPlan, true);
    Test.assertEqual(model.goalSeconds, 4200);
    Test.assertEqual(model.stages.size(), 3);
    Test.assertEqual(model.stages[0].category, CAT_RUN);
    Test.assertEqual(model.stages[1].category, CAT_ROXZONE);
    Test.assertEqual(model.stages[2].category, CAT_STATION);
    return true;
}

(:test)
function testDivisionLabels(logger as Test.Logger) as Boolean {
    var model = new RaceModel();
    model.divisionIndex = 0;
    Test.assertEqual(model.getDivisionLabel(), "OPEN M");
    model.divisionIndex = 1;
    Test.assertEqual(model.getDivisionLabel(), "OPEN W");
    model.divisionIndex = 2;
    Test.assertEqual(model.getDivisionLabel(), "PRO M");
    return true;
}
