-include .env
export

UCDP_UE_GIT_REPO ?= https://github.com/UnrealEngine/UnrealEngine
UCDP_UE_GIT_BRANCH ?= release
UCDP_UE_CLONE_DEST ?= UnrealEngine

UCDP_UE_DIR       ?= $(CURDIR)/UnrealEngine
UCDP_PROJECTS_DIR ?= $(CURDIR)/Projects

UCDP_CONTAINER_NAME ?= ucdp
UCDP_IMAGE_NAME ?= ucdp:24.04
UCDP_IMAGE_USER_NAME ?= ucdp
UCDP_IMAGE_USER_UID ?= $(shell id -u)


.PHONY: clone-ue
clone-ue:
	@if [ -d "$(UCDP_UE_CLONE_DEST)/.git" ]; then \
		echo "Unreal Engine repository already exists at $(UCDP_UE_CLONE_DEST). Skipping clone."; \
	else \
		echo "Cloning Unreal Engine ($(UCDP_UE_GIT_BRANCH)) into $(UCDP_UE_CLONE_DEST)..."; \
		git clone --branch $(UCDP_UE_GIT_BRANCH) --single-branch --depth 1 $(UCDP_UE_GIT_REPO) $(UCDP_UE_CLONE_DEST); \
	fi

.PHONY: copy-samples
copy-samples:
	@mkdir -p $(UCDP_PROJECTS_DIR)
	@echo "Copying templates and samples into $(UCDP_PROJECTS_DIR)..."
	@cp -r --update=none "$(UCDP_UE_DIR)/Templates/"* "$(UCDP_PROJECTS_DIR)/"
	@cp -r --update=none "$(UCDP_UE_DIR)/Samples/Games/"* "$(UCDP_PROJECTS_DIR)/"
	@echo "Done!"

.PHONY: build-image
build-image:
	docker build \
		--build-arg USER_NAME=$(UCDP_IMAGE_USER_NAME) \
		--build-arg USER_UID=$(UCDP_IMAGE_USER_UID) \
		-t $(UCDP_IMAGE_NAME) .

.PHONY: run
run:
	docker run -it --rm \
		--name $(UCDP_CONTAINER_NAME) \
		-v $(UCDP_UE_DIR):/home/$(UCDP_IMAGE_USER_NAME)/workspace/UnrealEngine \
		-v $(UCDP_PROJECTS_DIR):/home/$(UCDP_IMAGE_USER_NAME)/workspace/Projects \
		$(UCDP_IMAGE_NAME)
