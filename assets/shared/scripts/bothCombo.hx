// opp notes count towards combo too, why should bf have all the fun

var lastOpp:Float = 0;
var lastBf:Float = 0;
var resync:Bool = true;
// same file in assets/scripts and assets/shared/scripts loads twice, only the first one counts
var on:Bool = getVar('bothCombo') != true;
setVar('bothCombo', true);

function onSongStart() resync = true;

function onUpdatePost(elapsed:Float)
{
	var pf = game.playfield;
	if (!on || pf == null) return;

	var opp:Float = pf.oppChartNotesPassed;
	var bf:Float = pf.chartNotesPassed;
	// first frame after a skip the counts jump, dont dump the whole song into the combo
	if (resync || opp < lastOpp || bf < lastBf) {
		lastOpp = opp;
		lastBf = bf;
		resync = false;
		return;
	}

	var n:Float = opp - lastOpp;
	// botplay skips bf hits on the playfield so count those here too
	if (game.cpuControlled) n += bf - lastBf;
	lastOpp = opp;
	lastBf = bf;
	if (n > 0) bump(n);
}

// old note path, playfield songs never call this from hscript
function opponentNoteHit(note:Note)
{
	if (!on || game.playfield != null || note.isSustainNote) return;
	bump(1);
}

function bump(n:Float)
{
	game.combo = Std.int(Math.min(game.combo + n, 2147483647));
	popNums();
}

// popUpScore minus the rating and the score stuff
function popNums()
{
	if (!game.showComboNum) return;
	var grp = game.comboGroup;
	if (!ClientPrefs.data.comboStacking && grp.members.length > 0) {
		for (spr in grp.members.copy()) {
			if (spr == null) continue;
			grp.remove(spr);
			spr.destroy();
		}
	}

	var folder:String = '';
	var aa:Bool = ClientPrefs.data.antialiasing;
	if (PlayState.stageUI != 'normal') {
		folder = PlayState.uiPrefix + 'UI/';
		aa = !PlayState.isPixelStage;
	}

	var rate:Float = game.playbackRate;
	var str:String = StringTools.lpad(Std.string(game.combo), '0', 3);
	for (i in 0...str.length) {
		var num:FlxSprite = new FlxSprite().loadGraphic(Paths.image(folder + 'num' + str.charAt(i) + PlayState.uiPostfix));
		num.screenCenter();
		num.x = FlxG.width * 0.35 + (43 * i) - 90 + ClientPrefs.data.comboOffset[2];
		num.y += 80 - ClientPrefs.data.comboOffset[3];
		if (!PlayState.isPixelStage) num.setGraphicSize(Std.int(num.width * 0.5));
		else num.setGraphicSize(Std.int(num.width * PlayState.daPixelZoom));
		num.updateHitbox();

		num.acceleration.y = FlxG.random.int(200, 300) * rate * rate;
		num.velocity.y -= FlxG.random.int(140, 160) * rate;
		num.velocity.x = FlxG.random.float(-5, 5) * rate;
		num.visible = !ClientPrefs.data.hideHud;
		num.antialiasing = aa;
		grp.add(num);

		FlxTween.tween(num, {alpha: 0}, 0.2 / rate, {
			onComplete: function(t) num.destroy(),
			startDelay: Conductor.crochet * 0.002 / rate
		});
	}
}
