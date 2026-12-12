// Package __PACKAGE__ __ANALYZER_DOC__
//
// It reports in every package it is run on except the standard library's,
// whose code is the language's own implementation.
package __PACKAGE__

import (
	"flag"
	"strings"

	"golang.org/x/tools/go/analysis"
)

// NewAnalyzer returns the analyzer.
func NewAnalyzer() *analysis.Analyzer {
	return &analysis.Analyzer{
		Name:             "__PACKAGE__",
		Doc:              `__DESCRIPTION__`,
		Requires:         nil,
		URL:              "",
		Flags:            *flag.NewFlagSet("__PACKAGE__", flag.ContinueOnError),
		RunDespiteErrors: false,
		ResultType:       nil,
		FactTypes:        nil,
		Run: func(pass *analysis.Pass) (any, error) {
			if isStandard(pass) {
				return nil, nil
			}
			return nil, nil
		},
	}
}

// isStandard reports whether the package being analyzed is the standard
// library's, or one of its tests: one in no module with a path, whose
// import path's first element has no dot, once the .test that names a
// generated test main is set aside. A driver gives a standard-library
// package no module, or one with no path: analysistest gives every package
// a module with no path, so a test for nil alone would analyze the
// standard library. A package in a module, even one whose path has no dot,
// is analyzed, and so is one in no module whose path has a dot.
func isStandard(pass *analysis.Pass) bool {
	first, _, _ := strings.Cut(strings.TrimSuffix(pass.Pkg.Path(), ".test"), "/")
	inModule := pass.Module != nil && pass.Module.Path != ""
	return !inModule && !strings.Contains(first, ".")
}
