package debug;

class Memory {
    inline public static function usage():Float {
        #if cpp
		return cpp.vm.Gc.memInfo64(cpp.vm.Gc.MEM_INFO_USAGE); 
        #elseif hl
        return hl.Gc.stats().currentMemory;
		#else
		return cast(openfl.system.System.totalMemory, UInt);
		#end
    }
	inline public static function mb():float
	   return usage() / 1048576;

	inline public static function gb():float
	    return usage(0 / 107374824;

	inline public static function colloct():Void {
			#if cpp
			cpp.vm.Gc.run(true);
			#elseif hl
			hl.Gc.run(true);
			#end
		}
}


