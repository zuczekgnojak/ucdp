-include .env
export

UCDP_UE_GIT_REPO ?= https://github.com/UnrealEngine/UnrealEngine
UCDP_UE_GIT_BRANCH ?= release
UCDP_UE_CLONE_DEST ?= UnrealEngine

UCDP_UE_DIR       ?= $(CURDIR)/UnrealEngine
UCDP_PROJECTS_DIR ?= $(CURDIR)/Projects
UCDP_UE_CONFIG_DIR ?= $(CURDIR)/ue-config

UCDP_CONTAINER_NAME ?= ucdp
UCDP_IMAGE_NAME ?= ucdp:24.04
UCDP_IMAGE_USER_NAME ?= ucdp
UCDP_IMAGE_USER_UID ?= $(shell id -u)
UCDP_HOST_DOCKER_GID ?= $(shell getent group docker | cut -d: -f3)
UCDP_CONTAINER_NAME ?= ucdp
UCDP_CONTAINER_VOLUMES = \
	-v $(UCDP_UE_DIR):/home/$(UCDP_IMAGE_USER_NAME)/workspace/UnrealEngine \
	-v $(UCDP_PROJECTS_DIR):/home/$(UCDP_IMAGE_USER_NAME)/workspace/Projects \
	-v $(UCDP_UE_CONFIG_DIR):/home/$(UCDP_IMAGE_USER_NAME)/.config \
	-v /var/run/docker.sock:/var/run/docker.sock

UCDP_CONTAINER_CPUS   ?= 4
UCDP_CONTAINER_MEMORY ?= 8g
UCDP_CONTAINER_LIMITS = \
	--cpus=$(UCDP_CONTAINER_CPUS) \
	--memory=$(UCDP_CONTAINER_MEMORY) \
	--memory-swap=$(UCDP_CONTAINER_MEMORY)

UCDP_CONTAINER_OPTIONS = \
	--group-add $(UCDP_HOST_DOCKER_GID) \
	$(UCDP_CONTAINER_LIMITS) \
	$(UCDP_CONTAINER_VOLUMES)

.PHONY: clone-ue
clone-ue:
	@if [ -d "$(UCDP_UE_CLONE_DEST)/.git" ]; then \
		echo "Unreal Engine repository already exists at $(UCDP_UE_CLONE_DEST). Skipping clone."; \
	else \
		echo "Cloning Unreal Engine ($(UCDP_UE_GIT_BRANCH)) into $(UCDP_UE_CLONE_DEST)..."; \
		git clone --branch $(UCDP_UE_GIT_BRANCH) --single-branch --depth 1 $(UCDP_UE_GIT_REPO) $(UCDP_UE_CLONE_DEST); \
		echo "Creating supporting directories ($(UCDP_PROJECTS_DIR), $(UCDP_UE_CONFIG_DIR))" \
		mkdir -p $(UCDP_PROJECTS_DIR) $(UCDP_UE_CONFIG_DIR) \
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
		--no-cache \
		--build-arg USER_NAME=$(UCDP_IMAGE_USER_NAME) \
		--build-arg USER_UID=$(UCDP_IMAGE_USER_UID) \
		-t $(UCDP_IMAGE_NAME) .

.PHONY: run
run:
	docker run --rm -it \
		--name $(UCDP_CONTAINER_NAME) \
		$(UCDP_CONTAINER_OPTIONS) \
		$(UCDP_IMAGE_NAME)

.PHONY: container-cmd
container-cmd:
	@if [ -z "$(CMD)" ]; then \
		echo "Usage: make container-cmd CMD=\"<command>\""; \
		exit 1; \
	fi
	docker run --rm -i \
		$(UCDP_CONTAINER_OPTIONS) \
		$(UCDP_IMAGE_NAME) \
		bash -c "$(CMD)"

UCDP_SETUP_ARGS ?= --no-cache \
                --exclude=Win32 --exclude=Win64 --exclude=Mac \
                --exclude=Android --exclude=IOS --exclude=TVOS --exclude=VisionOS \
                --exclude=LinuxArm64 \
                --exclude=FeaturePacks --exclude=Samples

.PHONY: ue-setup
ue-setup:
	@$(MAKE) container-cmd CMD="./Setup.sh $(UCDP_SETUP_ARGS)"

.PHONY: ue-generate-project-files
ue-generate-project-files:
	@$(MAKE) container-cmd CMD="./GenerateProjectFiles.sh -Platforms=Linux"
