-include .env
export

UCDP_UE_GIT_REPO ?= https://github.com/UnrealEngine/UnrealEngine
UCDP_UE_GIT_BRANCH ?= release
UCDP_UE_CLONE_DEST ?= UnrealEngine

UCDP_CONTAINER_NAME ?= ucdp
UCDP_IMAGE_NAME ?= ucdp:24.04
UCDP_IMAGE_USER_NAME ?= ucdp
UCDP_IMAGE_USER_UID ?= $(shell id -u)
UCDP_HOST_DOCKER_GID ?= $(shell getent group docker | cut -d: -f3)
UCDP_CONTAINER_NAME ?= ucdp


UCDP_LOCAL_UE_DIR 				?= $(CURDIR)/UnrealEngine
UCDP_CONTAINER_UE_DIR 			?= /home/$(UCDP_IMAGE_USER_NAME)/UnrealEngine

UCDP_LOCAL_PROJECTS_DIR 		?= $(CURDIR)/Projects
UCDP_CONTAINER_PROJECTS_DIR 	?= /home/$(UCDP_IMAGE_USER_NAME)/Projects

UCDP_LOCAL_UE_CONFIG_DIR 		?= $(CURDIR)/ue-config
UCDP_CONTAINER_UE_CONFIG_DIR 	?= /home/$(UCDP_IMAGE_USER_NAME)/.config

UCDP_LOCAL_AUXILIARIES_DIR 		?= $(CURDIR)/auxiliaries
UCDP_CONTAINER_AUXILIARIES_DIR 	?= /home/$(UCDP_IMAGE_USER_NAME)/auxiliaries

UCDP_LOCAL_NUGET_CACHE_DIR 		?= $(CURDIR)/.nuget-cache
UCDP_CONTAINER_NUGET_CACHE_DIR 	?= /home/$(UCDP_IMAGE_USER_NAME)/.nuget



UCDP_CONTAINER_VOLUMES = \
	-v $(UCDP_LOCAL_UE_DIR):$(UCDP_CONTAINER_UE_DIR) \
	-v $(UCDP_LOCAL_PROJECTS_DIR):$(UCDP_CONTAINER_PROJECTS_DIR) \
	-v $(UCDP_LOCAL_UE_CONFIG_DIR):$(UCDP_CONTAINER_UE_CONFIG_DIR) \
	-v $(UCDP_LOCAL_AUXILIARIES_DIR):$(UCDP_CONTAINER_AUXILIARIES_DIR) \
	-v $(UCDP_LOCAL_NUGET_CACHE_DIR):$(UCDP_CONTAINER_NUGET_CACHE_DIR) \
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
	@cp -r --update=none "$(UCDP_LOCAL_UE_DIR)/Templates/"* "$(UCDP_PROJECTS_DIR)/"
	@cp -r --update=none "$(UCDP_LOCAL_UE_DIR)/Samples/Games/"* "$(UCDP_PROJECTS_DIR)/"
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
                --exclude=Android --exclude=TVOS --exclude=VisionOS \
                --exclude=LinuxArm64 \
                --exclude=Engine/Binaries/IOS \
                --exclude=Engine/Binaries/ThirdParty/IOS \
                --exclude=Engine/Source/ThirdParty/IOS \
                --exclude=Engine/Extras/ThirdPartyNotUE/IOS \
                --exclude=FeaturePacks --exclude=Samples

.PHONY: ue-setup
ue-setup:
	@$(MAKE) container-cmd CMD="./Setup.sh $(UCDP_SETUP_ARGS)"

.PHONY: ue-generate-project-files
ue-generate-project-files:
	@$(MAKE) container-cmd CMD="./GenerateProjectFiles.sh -Platforms=Linux"


BUILD_HORDE_SCRIPT_PATH = $(UCDP_CONTAINER_AUXILIARIES_DIR)/BuildHordeImages.xml

.PHONY: horde-build
horde-build:
	@$(MAKE) container-cmd CMD="./Engine/Build/BatchFiles/RunUAT.sh BuildGraph -Clean -Script=$(BUILD_HORDE_SCRIPT_PATH) -Target='$(HORDE_TARGET)' -set:AuxDir=$(UCDP_CONTAINER_AUXILIARIES_DIR)"

.PHONY: horde-build-all
horde-build-all:
	@$(MAKE) horde-build HORDE_TARGET="Build All"

.PHONY: horde-build-server
horde-build-server:
	@$(MAKE) horde-build HORDE_TARGET="Build HordeServer"

.PHONY: horde-build-agent
horde-build-agent:
	@$(MAKE) horde-build HORDE_TARGET="Build HordeAgent"

.PHONY: horde-build-ui
horde-build-ui:
	@$(MAKE) horde-build HORDE_TARGET="Build HordeUI"


.PHONY: copy-auxiliaries
copy-auxiliaries:
	@$(MAKE) horde-build HORDE_TARGET="Stage Auxiliaries"
