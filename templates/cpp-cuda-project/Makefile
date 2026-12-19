.PHONY: debug relwithdebinfo release asan run sanitize racecheck clean

PROJECT := __PROJECT_NAME__

debug:
	cmake --preset debug
	cmake --build --preset debug

relwithdebinfo:
	cmake --preset relwithdebinfo
	cmake --build --preset relwithdebinfo

release:
	cmake --preset release
	cmake --build --preset release

asan:
	cmake --preset asan
	cmake --build --preset asan

run: relwithdebinfo
	./build/relwithdebinfo/$(PROJECT)

sanitize: relwithdebinfo
	compute-sanitizer --tool memcheck --show-backtrace=yes ./build/relwithdebinfo/$(PROJECT)

racecheck: relwithdebinfo
	compute-sanitizer --tool racecheck --show-backtrace=yes ./build/relwithdebinfo/$(PROJECT)

clean:
	rm -rf build compile_commands.json
