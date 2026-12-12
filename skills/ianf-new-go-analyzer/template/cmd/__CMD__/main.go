// Command __CMD__ runs the __PACKAGE__ analyzer. Run it
// on the pattern ./... to read the module's own packages, test files among
// them.
package main

import (
	"golang.org/x/tools/go/analysis/singlechecker"

	"__MODULE__/__PACKAGE__"
)

func main() {
	singlechecker.Main(__PACKAGE__.NewAnalyzer())
}
