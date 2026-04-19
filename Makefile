.PHONY: release

release:
ifndef TAG
	$(error TAG is required: make release TAG=v1.0.0)
endif
	git tag $(TAG)
	git push origin $(TAG)
