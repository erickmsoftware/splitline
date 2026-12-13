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

(:test)
function testFormatCyclingAndDivisionSelection(logger as Test.Logger) as Boolean {
    var model = new RaceModel();
    model.setFormatIndex(0);
    Test.assertEqual(model.formatIndex, 0);

    model.nextFormat();
    Test.assertEqual(model.formatIndex, 1);
    model.nextFormat();
    Test.assertEqual(model.formatIndex, 2);
    model.nextFormat();
    Test.assertEqual(model.formatIndex, 3);
    Test.assertEqual(model.getFormatLabel(), "BRICK 4x1");
    Test.assertEqual(model.stages.size(), 12);
    model.nextFormat();
    Test.assertEqual(model.formatIndex, 0);

    model.prevFormat();
    Test.assertEqual(model.formatIndex, 3);
    model.prevFormat();
    Test.assertEqual(model.formatIndex, 2);
    model.prevFormat();
    Test.assertEqual(model.formatIndex, 1);
    model.prevFormat();
    Test.assertEqual(model.formatIndex, 0);

    model.setDivisionIndex(3);
    Test.assertEqual(model.getDivisionLabel(), "PRO W");
    model.setDivisionIndex(99); // Out-of-bounds must be ignored
    Test.assertEqual(model.divisionIndex, 3);
    model.setFormatIndex(-1); // Out-of-bounds must be ignored
    Test.assertEqual(model.formatIndex, 0);

    model.goalSeconds = 4200;
    model.adjustGoalMinutes(2);
    Test.assertEqual(model.goalSeconds, 4320);
    model.adjustGoalMinutes(-200); // Should clamp at 2700s
    Test.assertEqual(model.goalSeconds, 2700);

    var cue = model.getStageCoachCue(model.stages[0]);
    Test.assertEqual(cue.size(), 2);
    Test.assert(model.getProjectedFinishSeconds() >= 60);
    return true;
}

(:test)
function testOnWatchCoachingFeatures(logger as Test.Logger) as Boolean {
    var model = new RaceModel();
    var initialCoach = model.coachEnabled;
    model.toggleCoach();
    Test.assertEqual(model.coachEnabled, !initialCoach);
    model.toggleCoach();
    Test.assertEqual(model.coachEnabled, initialCoach);

    model.setFormatIndex(0);
    model.setDivisionIndex(2); // PRO M
    var lines = model.getLiveCoachLines();
    Test.assertEqual(lines.size(), 3);
    Test.assert(model.getStageNoRepTrap(model.stages[0]).length() > 0);

    for (var i = 0; i < 8; i++) {
        var card = model.getStationCoachCard(i);
        Test.assertEqual(card.size(), 5);
    }
    var proPush = model.getStationCoachCard(1);
    Test.assert(proPush[1].find("202kg") != null);

    Test.assertEqual(model.getRelevantStationIndex(), 0);
    model.lastFinishTotalSec = 4200;
    model.lastFinishRoxSec = 600;
    Test.assert(model.getPostRaceCoachTakeaway().find("ROXZONE") != null);

    var initialMetric = model.useMetric;
    model.toggleUnits();
    Test.assertEqual(model.useMetric, !initialMetric);
    if (!model.useMetric) {
        var impPush = model.getStationCoachCard(1);
        Test.assert(impPush[1].find("lb") != null);
    }
    model.toggleUnits();

    var syncPayload = {
        "goal" => 4140,
        "metric" => false,
        "rox" => 35,
        "coach" => false,
        "div" => "PRO W",
        "fmt" => "halfSim",
        "segs" => [
            { "c" => "R1", "n" => "Run 1", "s" => "0.62 mi", "t" => 210 }
        ]
    };
    model.applySyncedPlan(syncPayload);
    Test.assertEqual(model.useMetric, false);
    Test.assertEqual(model.roxAlertSeconds, 35);
    Test.assertEqual(model.coachEnabled, false);
    Test.assertEqual(model.getDivisionLabel(), "PRO W");
    Test.assertEqual(model.formatIndex, 1);

    var ghostPayload = {
        "goal" => 4000,
        "mode" => "ghost",
        "label" => "GHOST PR",
        "segs" => [
            { "c" => "R1", "n" => "Run 1", "s" => "1000m", "t" => 220 }
        ]
    };
    model.applySyncedPlan(ghostPayload);
    Test.assertEqual(model.isGhostMode(), true);
    Test.assertEqual(model.isWorkoutMode(), false);
    Test.assertEqual(model.getFormatLabel(), "GHOST PR");

    var workoutPayload = {
        "goal" => 1800,
        "mode" => "workout",
        "label" => "SLED BRICK",
        "segs" => [
            { "c" => "SP", "n" => "Sled Push", "s" => "50m", "t" => 180 }
        ]
    };
    model.applySyncedPlan(workoutPayload);
    Test.assertEqual(model.isWorkoutMode(), true);
    Test.assertEqual(model.getFormatLabel(), "SLED BRICK");

    model.nextFormat();
    Test.assertEqual(model.isGhostMode(), false);
    Test.assertEqual(model.isWorkoutMode(), false);
    return true;
}
