.PHONY: build build-backup build-monitor up down logs clean help push
 
PROJECT_NAME := cipher-watch
VERSION ?= 2.0.0
REGISTRY ?= docker.io
NAMESPACE ?= coderv1304
 
help:
	@echo "make build       - Build all images"
	@echo "make up          - Start services"
	@echo "make down        - Stop services"
	@echo "make logs        - View logs"
	@echo "make clean       - Remove containers"
	@echo "make push        - Push to Docker Hub"
 
build: build-backup build-monitor
	@echo "✓ All images built"
 
build-backup:
	docker build -t $(PROJECT_NAME)-backup:$(VERSION) ./backup-image
 
build-monitor:
	docker build -t $(PROJECT_NAME)-monitor:$(VERSION) ./monitor-image
 
up:
	docker-compose up -d
 
down:
	docker-compose down
 
logs:
	docker-compose logs -f
 
clean:
	docker-compose down -v
	rm -rf backups logs data
 
push:
	docker tag $(PROJECT_NAME)-backup:$(VERSION) $(REGISTRY)/$(NAMESPACE)/$(PROJECT_NAME)-backup:$(VERSION)
	docker push $(REGISTRY)/$(NAMESPACE)/$(PROJECT_NAME)-backup:$(VERSION)
	docker tag $(PROJECT_NAME)-monitor:$(VERSION) $(REGISTRY)/$(NAMESPACE)/$(PROJECT_NAME)-monitor:$(VERSION)
	docker push $(REGISTRY)/$(NAMESPACE)/$(PROJECT_NAME)-monitor:$(VERSION)

