import json
import os
import re
import secrets
from datetime import datetime
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

from flask import Flask, request, jsonify
from flask_cors import CORS
from flask_sqlalchemy import SQLAlchemy
from werkzeug.security import generate_password_hash, check_password_hash

import pymysql
pymysql.install_as_MySQLdb()

app = Flask(__name__)
cors_origins = [
    origin.strip()
    for origin in os.environ.get(
        'CORS_ORIGINS',
        'http://localhost,http://127.0.0.1,http://10.0.2.2',
    ).split(',')
    if origin.strip()
]
CORS(app, origins=cors_origins)

db_url = os.environ.get('DATABASE_URL', '').strip()
using_local_sqlite = not db_url
if using_local_sqlite:
    local_db_dir = Path(__file__).resolve().parent / 'instance'
    local_db_dir.mkdir(parents=True, exist_ok=True)
    local_db_path = (local_db_dir / 'enzyxnova-dev.sqlite3').as_posix()
    db_url = 'sqlite:///' + local_db_path
app.config['SQLALCHEMY_DATABASE_URI'] = db_url
app.config['SQLALCHEMY_TRACK_MODIFICATIONS'] = False

db = SQLAlchemy(app)


# ─────────────────────────────────────────
# MODELS
# ─────────────────────────────────────────

class User(db.Model):
    __tablename__ = 'users'
    id            = db.Column(db.Integer, primary_key=True)
    name          = db.Column(db.String(120), nullable=False)
    email         = db.Column(db.String(150), unique=True, nullable=False)
    password      = db.Column(db.String(255), nullable=False)
    institution   = db.Column(db.String(200))
    research_area = db.Column(db.String(150))
    user_type     = db.Column(db.String(30), default='Student')
    created_at    = db.Column(db.DateTime, default=datetime.utcnow)


class ActiveSession(db.Model):
    __tablename__ = 'active_sessions'
    id         = db.Column(db.Integer, primary_key=True)
    user_id    = db.Column(db.Integer, nullable=False)
    token      = db.Column(db.String(64), unique=True, nullable=False)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)


class Analysis(db.Model):
    __tablename__ = 'analyses'
    id            = db.Column(db.Integer, primary_key=True)
    analysis_code = db.Column(db.String(30), unique=True, nullable=False)
    user_id       = db.Column(db.Integer, nullable=False)
    protein_name  = db.Column(db.String(150))
    uniprot       = db.Column(db.String(30))
    pdb_id        = db.Column(db.String(10))
    ec_number     = db.Column(db.String(30))
    organism      = db.Column(db.String(150))
    length        = db.Column(db.Integer)
    chains        = db.Column(db.Integer)
    ligand        = db.Column(db.String(150))
    input_type    = db.Column(db.String(30))
    modules       = db.Column(db.JSON)
    confidence    = db.Column(db.Integer, default=0)
    results       = db.Column(db.JSON)
    created_at    = db.Column(db.DateTime, default=datetime.utcnow)


class SavedProtein(db.Model):
    __tablename__ = 'saved_proteins'
    id           = db.Column(db.Integer, primary_key=True)
    user_id      = db.Column(db.Integer, nullable=False)
    name         = db.Column(db.String(150))
    pdb_id       = db.Column(db.String(10))
    organism     = db.Column(db.String(150))
    enzyme_class = db.Column(db.String(60))
    saved_at     = db.Column(db.DateTime, default=datetime.utcnow)


class ReportFile(db.Model):
    __tablename__ = 'reports'
    id           = db.Column(db.Integer, primary_key=True)
    user_id      = db.Column(db.Integer, nullable=False)
    analysis_id  = db.Column(db.Integer)
    title        = db.Column(db.String(200))
    protein_name = db.Column(db.String(150))
    format       = db.Column(db.String(10), default='PDF')
    size         = db.Column(db.String(20))
    created_at   = db.Column(db.DateTime, default=datetime.utcnow)


# ─────────────────────────────────────────
# HELPERS
# ─────────────────────────────────────────

def current_user_from_token():
    token = request.headers.get('Authorization', '').replace('Bearer ', '').strip()
    if not token:
        return None
    session = ActiveSession.query.filter_by(token=token).first()
    if not session:
        return None
    return User.query.get(session.user_id)


def user_to_dict(u):
    return {
        'id': u.id, 'name': u.name, 'email': u.email,
        'institution': u.institution, 'researchArea': u.research_area,
        'userType': u.user_type,
    }


def next_analysis_code():
    year   = datetime.utcnow().year
    prefix = f'ENZ-{year}-'
    last   = (Analysis.query.filter(Analysis.analysis_code.like(f'{prefix}%'))
              .order_by(Analysis.id.desc()).first())
    seq = 1
    if last:
        try:
            seq = int(last.analysis_code.split('-')[-1]) + 1
        except ValueError:
            seq = Analysis.query.count() + 1
    return f'{prefix}{seq:04d}'


def analysis_to_history_dict(a):
    return {
        'id': a.analysis_code, 'proteinName': a.protein_name,
        'createdAt': a.created_at.isoformat(), 'inputType': a.input_type,
        'pdbId': a.pdb_id, 'ligand': a.ligand,
        'modules': a.modules or [], 'confidence': a.confidence,
    }


def analysis_to_full_dict(a):
    return {
        'id': a.analysis_code, 'createdAt': a.created_at.isoformat(),
        'protein': {
            'name': a.protein_name, 'uniprot': a.uniprot, 'pdbId': a.pdb_id,
            'ecNumber': a.ec_number, 'organism': a.organism,
            'length': a.length, 'chains': a.chains, 'ligand': a.ligand,
        },
        'inputType': a.input_type, 'modules': a.modules or [],
        'confidence': a.confidence, 'results': a.results or {},
    }


# ─────────────────────────────────────────
# AUTH
# ─────────────────────────────────────────

@app.route('/signup', methods=['POST'])
def signup():
    try:
        data     = request.get_json(force=True) or {}
        name     = (data.get('name') or '').strip()
        email    = (data.get('email') or '').strip().lower()
        password = data.get('password') or ''
        if not name or not email or not password:
            return jsonify({'error': 'Name, email and password are required'}), 400
        if not re.match(r'^[^@\s]+@[^@\s]+\.[^@\s]+$', email):
            return jsonify({'error': 'Enter a valid email address'}), 400
        if User.query.filter_by(email=email).first():
            return jsonify({'error': 'An account with this email already exists'}), 409
        user = User(
            name=name, email=email, password=generate_password_hash(password),
            institution=(data.get('institution') or '').strip() or None,
            research_area=(data.get('researchArea') or '').strip() or None,
            user_type=data.get('userType') or 'Student',
        )
        db.session.add(user)
        db.session.commit()
        token = secrets.token_hex(32)
        db.session.add(ActiveSession(user_id=user.id, token=token))
        db.session.commit()
        return jsonify({'message': 'Account created', 'token': token, 'user': user_to_dict(user)}), 201
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 500


@app.route('/login', methods=['POST'])
def login():
    try:
        data     = request.get_json(force=True) or {}
        email    = (data.get('email') or '').strip().lower()
        password = data.get('password') or ''
        user     = User.query.filter_by(email=email).first()
        if not user or not check_password_hash(user.password, password):
            return jsonify({'error': 'Incorrect email or password'}), 401
        token = secrets.token_hex(32)
        db.session.add(ActiveSession(user_id=user.id, token=token))
        db.session.commit()
        return jsonify({'message': 'Logged in', 'token': token, 'user': user_to_dict(user)}), 200
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 500


@app.route('/logout', methods=['POST'])
def logout():
    try:
        token = request.headers.get('Authorization', '').replace('Bearer ', '').strip()
        ActiveSession.query.filter_by(token=token).delete()
        db.session.commit()
        return jsonify({'message': 'Logged out'}), 200
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 500


@app.route('/get_current_user', methods=['GET'])
def get_current_user():
    user = current_user_from_token()
    if not user:
        return jsonify({'error': 'Not authenticated'}), 401
    return jsonify(user_to_dict(user)), 200


@app.route('/analyze', methods=['POST'])
def analyze():
    if not current_user_from_token():
        return jsonify({'error': 'Not authenticated'}), 401

    api_key = os.environ.get('GROQ_API_KEY', '').strip()
    if not api_key:
        return jsonify({'error': 'Analysis provider is not configured on the backend.'}), 503

    data = request.get_json(silent=True)
    if not isinstance(data, dict):
        return jsonify({'error': 'A JSON request body is required'}), 400
    messages = data.get('messages')
    if not isinstance(messages, list) or not messages:
        return jsonify({'error': 'Analysis messages are required'}), 400
    if any(
        not isinstance(message, dict)
        or not isinstance(message.get('role'), str)
        or not isinstance(message.get('content'), str)
        for message in messages
    ):
        return jsonify({'error': 'Analysis messages have an invalid format'}), 400

    provider_payload = {
        'model': os.environ.get('GROQ_MODEL', 'openai/gpt-oss-120b'),
        'temperature': 0.3,
        'response_format': {'type': 'json_object'},
        'messages': messages,
    }
    provider_request = Request(
        'https://api.groq.com/openai/v1/chat/completions',
        data=json.dumps(provider_payload).encode('utf-8'),
        headers={
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ' + api_key,
            'User-Agent': 'EnzyXNova/1.0',
        },
        method='POST',
    )
    try:
        with urlopen(provider_request, timeout=60) as provider_response:
            response_body = provider_response.read()
    except HTTPError as error:
        error_body = error.read().decode('utf-8', 'replace')
        app.logger.warning('Analysis provider returned HTTP %s: %s', error.code, error_body[:2000])
        return jsonify({'error': 'Analysis provider request failed.'}), 502
    except (URLError, TimeoutError, OSError) as error:
        app.logger.warning('Analysis provider request failed: %s', error)
        return jsonify({'error': 'Could not reach the analysis provider.'}), 502

    try:
        provider_result = json.loads(response_body.decode('utf-8'))
    except (UnicodeDecodeError, json.JSONDecodeError):
        return jsonify({'error': 'Analysis provider returned an unreadable response.'}), 502
    if not isinstance(provider_result, dict):
        return jsonify({'error': 'Analysis provider returned an invalid response.'}), 502
    return jsonify(provider_result), 200


@app.route('/profile/<int:user_id>', methods=['PUT'])
def update_profile(user_id):
    try:
        user = User.query.get(user_id)
        if not user:
            return jsonify({'error': 'User not found'}), 404
        data = request.get_json(force=True) or {}
        user.name          = (data.get('name') or user.name).strip()
        user.institution   = data.get('institution', user.institution)
        user.research_area = data.get('researchArea', user.research_area)
        user.user_type     = data.get('userType', user.user_type)
        db.session.commit()
        return jsonify({'message': 'Profile updated', 'user': user_to_dict(user)}), 200
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 500


# ─────────────────────────────────────────
# ANALYSES
# ─────────────────────────────────────────

@app.route('/analyses', methods=['POST'])
def save_analysis():
    try:
        data    = request.get_json(force=True) or {}
        user_id = data.get('userId')
        if not user_id:
            return jsonify({'error': 'userId is required'}), 400
        protein     = data.get('protein') or {}
        results     = data.get('results') or {}
        module_ids  = list(results.keys())
        confidences = [m.get('confidence', 0) for m in results.values() if isinstance(m, dict)]
        overall     = round(sum(confidences) / len(confidences)) if confidences else 0
        analysis = Analysis(
            analysis_code=next_analysis_code(), user_id=user_id,
            protein_name=protein.get('name'), uniprot=protein.get('uniprot'),
            pdb_id=protein.get('pdbId'), ec_number=protein.get('ecNumber'),
            organism=protein.get('organism'), length=protein.get('length'),
            chains=protein.get('chains'), ligand=protein.get('ligand'),
            input_type=data.get('inputType'), modules=module_ids,
            confidence=overall, results=results,
        )
        db.session.add(analysis)
        db.session.commit()
        return jsonify({'message': 'Analysis saved', 'analysis': analysis_to_full_dict(analysis)}), 201
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 500


@app.route('/analyses/<int:user_id>', methods=['GET'])
def list_analyses(user_id):
    try:
        analyses = (Analysis.query.filter_by(user_id=user_id)
                    .order_by(Analysis.created_at.desc()).all())
        return jsonify([analysis_to_history_dict(a) for a in analyses]), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 500


@app.route('/analyses/detail/<string:analysis_code>', methods=['GET'])
def analysis_detail(analysis_code):
    try:
        analysis = Analysis.query.filter_by(analysis_code=analysis_code).first()
        if not analysis:
            return jsonify({'error': 'Analysis not found'}), 404
        return jsonify(analysis_to_full_dict(analysis)), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 500


@app.route('/analyses/<string:analysis_code>', methods=['DELETE'])
def delete_analysis(analysis_code):
    try:
        analysis = Analysis.query.filter_by(analysis_code=analysis_code).first()
        if not analysis:
            return jsonify({'error': 'Analysis not found'}), 404
        db.session.delete(analysis)
        db.session.commit()
        return jsonify({'message': 'Analysis deleted'}), 200
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 500


# ─────────────────────────────────────────
# SAVED PROTEINS
# ─────────────────────────────────────────

@app.route('/saved_proteins', methods=['POST'])
def save_protein():
    try:
        data    = request.get_json(force=True) or {}
        user_id = data.get('userId')
        if not user_id:
            return jsonify({'error': 'userId is required'}), 400
        saved = SavedProtein(
            user_id=user_id, name=data.get('name'), pdb_id=data.get('pdbId'),
            organism=data.get('organism'), enzyme_class=data.get('enzymeClass'),
        )
        db.session.add(saved)
        db.session.commit()
        return jsonify({'message': 'Protein saved', 'id': saved.id}), 201
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 500


@app.route('/saved_proteins/<int:user_id>', methods=['GET'])
def list_saved_proteins(user_id):
    try:
        proteins = (SavedProtein.query.filter_by(user_id=user_id)
                    .order_by(SavedProtein.saved_at.desc()).all())
        return jsonify([{
            'id': p.id, 'name': p.name, 'pdbId': p.pdb_id,
            'organism': p.organism, 'enzymeClass': p.enzyme_class,
            'savedAt': p.saved_at.isoformat(),
        } for p in proteins]), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 500


@app.route('/saved_proteins/<int:protein_id>', methods=['DELETE'])
def delete_saved_protein(protein_id):
    try:
        protein = SavedProtein.query.get(protein_id)
        if not protein:
            return jsonify({'error': 'Saved protein not found'}), 404
        db.session.delete(protein)
        db.session.commit()
        return jsonify({'message': 'Removed from saved proteins'}), 200
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 500


# ─────────────────────────────────────────
# REPORTS
# ─────────────────────────────────────────

@app.route('/reports', methods=['POST'])
def save_report():
    try:
        data    = request.get_json(force=True) or {}
        user_id = data.get('userId')
        if not user_id:
            return jsonify({'error': 'userId is required'}), 400
        report = ReportFile(
            user_id=user_id, analysis_id=data.get('analysisId'),
            title=data.get('title'), protein_name=data.get('proteinName'),
            format=data.get('format', 'PDF'), size=data.get('size'),
        )
        db.session.add(report)
        db.session.commit()
        return jsonify({'message': 'Report recorded', 'id': report.id}), 201
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 500


@app.route('/reports/<int:user_id>', methods=['GET'])
def list_reports(user_id):
    try:
        reports = (ReportFile.query.filter_by(user_id=user_id)
                   .order_by(ReportFile.created_at.desc()).all())
        return jsonify([{
            'id': r.id, 'title': r.title, 'proteinName': r.protein_name,
            'createdAt': r.created_at.isoformat(), 'format': r.format, 'size': r.size,
        } for r in reports]), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 500


@app.route('/reports/<int:report_id>', methods=['DELETE'])
def delete_report(report_id):
    try:
        report = ReportFile.query.get(report_id)
        if not report:
            return jsonify({'error': 'Report not found'}), 404
        db.session.delete(report)
        db.session.commit()
        return jsonify({'message': 'Report deleted'}), 200
    except Exception as e:
        db.session.rollback()
        return jsonify({'error': str(e)}), 500


# ─────────────────────────────────────────
# DASHBOARD
# ─────────────────────────────────────────

@app.route('/dashboard/<int:user_id>', methods=['GET'])
def dashboard(user_id):
    try:
        user = User.query.get(user_id)
        if not user:
            return jsonify({'error': 'User not found'}), 404
        recent_analyses = (Analysis.query.filter_by(user_id=user_id)
                           .order_by(Analysis.created_at.desc()).limit(5).all())
        return jsonify({
            'user': user_to_dict(user),
            'stats': {
                'analysesCount'     : Analysis.query.filter_by(user_id=user_id).count(),
                'savedProteinsCount': SavedProtein.query.filter_by(user_id=user_id).count(),
                'reportsCount'      : ReportFile.query.filter_by(user_id=user_id).count(),
            },
            'recentAnalyses': [analysis_to_history_dict(a) for a in recent_analyses],
        }), 200
    except Exception as e:
        return jsonify({'error': str(e)}), 500


@app.route('/', methods=['GET'])
def health():
    return jsonify({'status': 'EnzyXNova backend is running'}), 200


if using_local_sqlite:
    with app.app_context():
        db.create_all()


if __name__ == '__main__':
    port = int(os.environ.get('PORT', 5000))
    app.run(host='0.0.0.0', port=port, debug=False)
