// Command __CMD__ runs the __PACKAGE__ analyzer. Run it on the pattern
// all, with -test=false, to read every package the program builds.
package main

import (
	"golang.org/x/tools/go/analysis/singlechecker"

	"__MODULE__/core/__PACKAGE__"
)

func main() {
	singlechecker.Main(__PACKAGE__.NewAnalyzer())
}
