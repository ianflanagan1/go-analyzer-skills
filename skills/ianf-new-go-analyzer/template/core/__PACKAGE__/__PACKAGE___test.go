package __PACKAGE___test

import (
	"testing"

	"golang.org/x/tools/go/analysis/analysistest"

	"__MODULE__/core/__PACKAGE__"
)

// Fixtures live under testdata/src at dotted import paths, such as
// example.com/violation, so that they don't count as the standard library's.

// The standard library's packages here have no comment that analysistest
// would read as a want expectation, as runtime's and time's do.
func TestTheStandardLibrarysOwnCodeIsNotReported(t *testing.T) {
	analysistest.Run(t, analysistest.TestData(), __PACKAGE__.NewAnalyzer(), "flag", "strconv")
}
