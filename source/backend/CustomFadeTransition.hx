package backend;

import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import openfl.Lib;

// firkdaghy night fun kngiu
class CustomFadeTransition extends MusicBeatSubstate
{
	public static var finishCallback:Void->Void;

	var isTransIn:Bool = false;

	var tiles:FlxTypedGroup<FlxSprite>;
	var tileDelays:Array<Float> = [];
	var startTime:Int = 0;
	var duration:Float = 0.5;
	var tileAnimTime:Float = 0.25;

	static inline var MAX_SCALE:Float = 1.95;

	public function new(duration:Float, isTransIn:Bool)
	{
		this.duration = 0.5;
		this.tileAnimTime = this.duration * 0.5;
		this.isTransIn = isTransIn;
		super();
	}

	override function create()
	{
		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];

		var width:Int = Std.int(FlxG.width / Math.max(camera.zoom, 0.001));
		var height:Int = Std.int(FlxG.height / Math.max(camera.zoom, 0.001));

		var tileSize:Int = 32;
		var cols:Int = Math.ceil(width / tileSize) + 2;
		var rows:Int = Math.ceil(height / tileSize) + 2;

		tiles = new FlxTypedGroup<FlxSprite>();
		add(tiles);

		var maxDelay:Float = Math.max(0.01, duration - tileAnimTime);

		for (y in 0...rows)
		{
			for (x in 0...cols)
			{
				var tile = new FlxSprite((x * tileSize) - 16, (y * tileSize) - 16).makeGraphic(24, 24, FlxColor.BLACK);
				tile.angle = 45;
				tile.scrollFactor.set();

				var normX:Float = (cols > 1) ? (1.0 - (x / (cols - 1))) : 0;
				var normY:Float = (rows > 1) ? (y / (rows - 1)) : 0;
				var progress:Float = (normX + normY) * 0.5;

				tileDelays.push(progress * maxDelay);

				var startScale:Float = isTransIn ? MAX_SCALE : 0.0;
				tile.scale.set(startScale, startScale);

				tiles.add(tile);
			}
		}

		super.create();
		startTime = Lib.getTimer();
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		var timer:Float = (Lib.getTimer() - startTime) / 1000.0;

		for (i in 0...tiles.members.length)
		{
			var tile = tiles.members[i];
			if (tile == null)
				continue;

			var localT:Float = FlxMath.bound((timer - tileDelays[i]) / tileAnimTime, 0, 1);
			var phaseT:Float = isTransIn ? (0.5 + localT * 0.5) : (localT * 0.5);
			var s:Float = Math.sin(phaseT * Math.PI) * MAX_SCALE;

			tile.scale.set(s, s);
		}

		if (timer >= duration)
		{
			close();
		}
	}

	// Don't delete this
	override function close():Void
	{
		super.close();

		if (finishCallback != null)
		{
			finishCallback();
			finishCallback = null;
		}
	}
}
