package states.editors.content;

import objects.Note;
import flixel.FlxBasic;
import flixel.group.FlxGroup.FlxTypedGroup;

// draws editor notes off a few shared sprites instead of one Note each
// lane by lane so flixel batches them, stacked notes only draw once
class EditorNoteDraw extends FlxBasic
{
	public var groups:Array<FlxTypedGroup<MetaNote>> = [];

	var heads:Map<String, Note> = [];
	var skin:String = null;
	var sus:FlxSprite;
	var lanes:Array<Array<MetaNote>> = [];
	var evs:Array<MetaNote> = [];

	// groups got rebuilt, redo the lane lists next draw
	public var dirty:Bool = true;
	// what actually got drawn last frame, for the info box
	public var drawn:Int = 0;
	var taps:Array<Array<Array<MetaNote>>> = [];
	var holds:Array<Array<Array<MetaNote>>> = [];
	var reach:Array<Float> = [];
	var lens:Array<Int> = [];
	var top:Float = 0;

	public function new()
	{
		super();
		active = false;
	}

	override function draw()
	{
		var cam:FlxCamera = cameras[0];
		if(cam == null) return;

		var key:String = '${PlayState.SONG.arrowSkin}|${PlayState.SONG.disableNoteRGB}|${PlayState.isPixelStage}';
		if(key != skin)
		{
			clearHeads();
			skin = key;
		}

		var grid:Float = ChartingState.GRID_SIZE;
		top = cam.scroll.y - grid;
		var bot:Float = cam.scroll.y + cam.height + grid;
		if(dirty || stale()) rebuild();
		for(l in lanes) l.resize(0);

		// only whats on screen, skip the whole stack on one pixel
		for (gi in 0...taps.length)
		{
			var from:Float = top - reach[gi] - grid;
			for(lane => arr in taps[gi]) if(arr.length > 0) walk(arr, lane, from, bot, true);
			for (lane => arr in holds[gi]) if(arr.length > 0) walk(arr, lane, from, bot, false);
		}

		drawn = evs.length;
		for (arr in lanes) drawn += arr.length;
		for (arr in lanes)
		{
			if(arr.length < 1) continue;
			// tails first so heads sit on top
			for (n in arr) if(n.hasSustain && !n.loaded) drawSus(n);
			for(n in arr)
			{
				if(n.loaded) n.draw();
				else drawHead(n);
			}
		}

		for (arr in lanes)
		{
			for(n in arr)
			{
				var txt:FlxText = n.typeText;
				if(txt == null || n.loaded || !txt.exists || !txt.visible) continue;
				txt.x = n.x + grid/2 - txt.width/2;
				txt.y = n.y + grid/2 - txt.height/2;
				txt.alpha = n.alpha;
				txt.cameras = cameras;
				txt.draw();
			}
		}

		for (e in evs) if(e.exists && e.visible) e.draw();
	}

	function stale():Bool
	{
		if(lens.length != groups.length) return true;
		for(i in 0...groups.length) if(groups[i].length != lens[i]) return true;
		return false;
	}

	function rebuild()
	{
		dirty = false;
		taps = [];
		holds = [];
		reach = [];
		lens = [];
		evs = [];
		for (g in groups)
		{
			var t:Array<Array<MetaNote>> = [];
			var h:Array<Array<MetaNote>> = [];
			var r:Float = 0;
			for (i in 0...g.length)
			{
				var n:MetaNote = g.members[i];
				if(n == null) continue;
				if(n.isEvent)
				{
					evs.push(n);
					continue;
				}
				var lane:Int = Std.int(n.songData[1]);
				if(lane < 0) lane = 0;
				var into:Array<Array<MetaNote>> = n.hasSustain ? h : t;
				while(into.length <= lane) into.push([]);
				into[lane].push(n);
				if(n.hasSustain && n.susH > r) r = n.susH;
			}
			taps.push(t);
			holds.push(h);
			reach.push(r);
			lens.push(g.length);
		}
	}

	function walk(arr:Array<MetaNote>, lane:Int, from:Float, to:Float, dedupe:Bool)
	{
		while(lanes.length <= lane) lanes.push([]);
		var out:Array<MetaNote> = lanes[lane];
		var grid:Float = ChartingState.GRID_SIZE;
		var len:Int = arr.length;
		var i:Int = lowerBound(arr, from, 0, len);
		while(i < len)
		{
			var n:MetaNote = arr[i];
			if(n.y > to) break;
			i++;
			if(!n.exists || !n.visible) continue;
			var hold:Bool = n.hasSustain;
			if(n.y + grid + (hold ? n.susH : 0) < top) continue;
			out.push(n);
			if(!dedupe || hold) continue;

			// everything till the next pixel is hidden under this one anyway
			var want:Float = n.y + 1;
			if(i < len && arr[i].y < want)
			{
				var step:Int = 1;
				var hi:Int = i;
				while(hi < len && arr[hi].y < want)
				{
					i = hi;
					hi += step;
					step <<= 1;
				}
				i = lowerBound(arr, want, i, hi < len ? hi : len);
			}
		}
	}

	static function lowerBound(arr:Array<MetaNote>, y:Float, lo:Int, hi:Int):Int
	{
		while(lo < hi)
		{
			var mid:Int = (lo + hi) >> 1;
			if(arr[mid].y < y) lo = mid + 1;
			else hi = mid;
		}
		return lo;
	}

	function drawHead(n:MetaNote)
	{
		var k:String = n.noteData + '|' + n.noteType;
		var s:Note = heads.get(k);
		if(s == null)
		{
			s = new Note(0, n.noteData, null, false, true);
			s.noteType = n.noteType;
			MetaNote.fit(s);
			s.scrollFactor.x = 0;
			s.active = false;
			heads.set(k, s);
		}
		var grid:Float = ChartingState.GRID_SIZE;
		s.x = n.x + (grid - s.width) / 2;
		s.y = n.y + (grid - s.height) / 2;
		var t:Float = n.tintAt == MetaNote.frame ? n.tint : 1;
		var c:FlxColor = t >= 1 ? FlxColor.WHITE : FlxColor.fromRGBFloat(t, t, t);
		if(s.color != c) s.color = c;
		s.alpha = n.alpha;
		s.cameras = cameras;
		s.draw();
	}

	function drawSus(n:MetaNote)
	{
		if(sus == null)
		{
			sus = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
			sus.scrollFactor.x = 0;
			sus.active = false;
		}
		var grid:Float = ChartingState.GRID_SIZE;
		sus.setGraphicSize(8, n.susH);
		sus.updateHitbox();
		sus.x = n.x + grid/2 - sus.width/2;
		sus.y = n.y + grid/2;
		sus.alpha = n.alpha;
		sus.cameras = cameras;
		sus.draw();
	}

	public function clearHeads()
	{
		for (s in heads) s.destroy();
		heads.clear();
	}

	override function destroy()
	{
		clearHeads();
		sus = flixel.util.FlxDestroyUtil.destroy(sus);
		groups = null;
		taps = holds = null;
		evs = null;
		super.destroy();
	}
}
