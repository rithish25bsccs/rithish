import '../../domain/entities/project.dart';
import '../../domain/repositories/project_repository.dart';
import '../local/dao/project_dao.dart';
import '../models/project_model.dart';

class ProjectRepositoryImpl implements ProjectRepository {
  ProjectRepositoryImpl(this._dao);
  final ProjectDao _dao;

  @override
  Future<List<Project>> getAllProjects() async {
    final models = await _dao.getAll();
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<Project?> getProjectById(String id) async {
    final model = await _dao.getById(id);
    return model?.toEntity();
  }

  @override
  Future<void> createProject(Project project) {
    return _dao.insert(ProjectModel.fromEntity(project));
  }

  @override
  Future<void> updateProject(Project project) {
    return _dao.update(ProjectModel.fromEntity(project));
  }

  @override
  Future<void> deleteProject(String id) {
    return _dao.delete(id);
  }
}
