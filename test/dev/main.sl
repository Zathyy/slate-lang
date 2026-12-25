module main;

import std.libc;
import std.core.ascii;

fn foo() {

}

struct Bar {
    a: i32;
}

fn Bar::new() -> Bar {

}

fn Bar.get(&self) -> (i32, bool) {

}

fn main() -> i32 {
    printf("%s", "Hello there\n");

    var my_very_special_variable: String = "bababoi";
    printf("%s\n", my_very_special_variable);

    is_alpha('h');

    var ba: Bada;

    var arena = Arena::init(4096);

    return 0;
}

module badoo;

struct Bada
{
 	a: i32;
}
